import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../models/game_stats.dart';
import '../models/player_stats.dart';

class ParsedGameData {
  final GameStats game;
  final List<PlayerStats> players;
  ParsedGameData({required this.game, required this.players});
}

/// Byte-level markers in the `FightHistory` binary format.
///
/// Reverse-engineered; not an official protocol spec. MLBB game patches can
/// change these at any time (see README warning), so keep this list in sync
/// with reality rather than assuming it's final.
class _Marker {
  /// Two-byte sequence that opens every per-player block.
  static const int blockStartA = 0x70;
  static const int blockStartB = 0x50;

  /// Opens the compact KDA block (hero/kills/deaths/assists/level/gold).
  static const int kdaBlock = 0x01;

  /// Opens the player nickname (followed by a length byte, then UTF-8 bytes).
  static const int nickname = 0x4d;

  /// Opens the player's numeric game account id (varint > 1,000,000).
  static const int playerId = 0x0e;

  /// Opens a generic `(fieldId, varintValue)` pair — see [_Field].
  static const int field = 0x0f;

  /// Opens a generic `(subId, length, utf8Bytes)` string field — same shape
  /// as [nickname] but with an extra id byte, e.g. clan name/tag.
  static const int namedString = 0x4f;

  /// Two-byte sequence that closes a per-player block.
  static const int blockEndA = 0x5f;
  static const int blockEndB = 0x58;

  /// Precedes the match duration (varint, milliseconds) near the footer.
  static const int duration = 0x04;
}

/// Tags inside the compact KDA block (after [_Marker.kdaBlock]).
class _KdaTag {
  static const int heroId = 0x02;
  static const int kills = 0x03;
  static const int deaths = 0x04;
  static const int assists = 0x05;
  static const int level = 0x06;
  /// Always present; almost always exactly `totalGold - 200` -- likely
  /// gold earned before the fixed starting bonus. Kept unused as a display
  /// value since [totalGold] already covers it.
  static const int unknown7 = 0x07;
  static const int totalGold = 0x08;
  /// Always present, only ever 1 or 2, perfectly split ~50/50 across
  /// players and uncorrelated with team or gender -- meaning unconfirmed.
  static const int unknown9 = 0x09;
  static const int minTag = 0x02;
  static const int maxTag = 0x09;
}

/// Field ids used with [_Marker.field] (`0x0f`).
///
/// Meanings below were confirmed by cross-referencing real match dumps.
/// Fields are typically omitted entirely when their value is 0 (protobuf-style
/// implicit defaults), so a missing key means "0", not "unknown".
class _Field {
  static const int flagId = 16; // profile flag/badge id, not asset-mapped yet
  static const int spellId = 15;
  static const int serverId = 17;
  // medal: 1/5/7 -> MVP icon (5 = MVP of the losing team, 7 = a rarer
  // variant, both used to infer team result below), 2/6 -> gold, 3 ->
  // silver, 4 -> bronze. See DataUtils.getMedalIcon for the full mapping.
  static const int score = 18;
  static const int damageHero = 19;
  static const int damageTower = 20;
  static const int damageTaken = 21;
  static const int teamId = 22;
  static const int clanId = 30;
  static const int partyId = 34;

  /// Sub-ids used with [_Marker.namedString] (`0x4f`), not [field]/`0x0f`.
  static const int clanName = 31;
  static const int clanTag = 32;
  static const int killStreak = 38;
  static const int roleSearch = 76; // role picked in matchmaking queue
  static const int roleGame = 77; // role actually played
  static const int goldJungle = 82;
  static const int ccDuration = 83;
  static const int healA = 84;
  static const int healB = 85;
  static const int goldKill = 86;
  static const int goldLane = 87;
  static const int skinId = 40; // equipped skin id, not asset-mapped yet

  /// Clan level. Only present when the player is in a clan at all -- this
  /// field and [clanId] are always both present or both absent together.
  static const int clanLevel = 75;

  /// Under active investigation, meaning not yet confirmed. Numbering is
  /// arbitrary (matches the raw field id), not a ranking.
  ///
  /// - [playerPower1] (raw 41) and [playerPower3] (raw 45) move in lockstep
  ///   (correlation ~0.99, roughly power3 = 9.4*power1 - 1114) and both climb
  ///   or drop by a small fixed step after every match depending on that
  ///   match's medal -- looks like the same "player power" stat shown at two
  ///   scales, possibly hidden MMR. Team-sum balance is much tighter in
  ///   solo/duo queue than when one team is a full 5-stack premade.
  /// - [playerPower2] (raw 42) moves opposite to the other two and appears
  ///   related via something like an inverse relationship, but is far
  ///   noisier -- not reliable to sum across a team.
  static const int playerPower1 = 41;
  static const int playerPower2 = 42;
  static const int playerPower3 = 45;

  // Reasonably confirmed.
  static const int listOrder = 24; // position in the 10-player roster, 1-5
  static const int gender = 35; // 0=unset, 1=male, 2=female

  // Fully unidentified, kept in case a pattern emerges later.
  static const int unknownField23 = 23;
  static const int unknownField26 = 26;
  static const int unknownField29 = 29;
  static const int unknownField37 = 37;
  static const int unknownField43 = 43;
  static const int unknownField46 = 46;
  static const int unknownField66 = 66;
  static const int unknownField68 = 68;
  static const int unknownField72 = 72;
  static const int unknownField73 = 73; // observed constant 103
  static const int unknownField78 = 78;
  static const int unknownField79 = 79;
  static const int unknownField80 = 80;
  static const int unknownField81 = 81;

  /// Sub-id used with [_Marker.namedString] for the player's relative
  /// avatar path (e.g. `dist/face/{server_id}/.../{uuid}.jpg`). No
  /// confirmed CDN host to resolve it against, so kept unused for now.
  static const int facePath = 27;

  /// Sub-id used with [_Marker.namedString]; always empty in every sample
  /// seen so far.
  static const int unknownString71 = 71;
}

class HistoryParser {
  static (int, int) _rv(Uint8List data, int offset) {
    int value = 0;
    int shift = 0;
    while (true) {
      if (offset >= data.length) return (0, offset);
      int b = data[offset];
      offset++;
      value |= (b & 0x7f) << shift;
      if ((b & 0x80) == 0) break;
      shift += 7;
    }
    return (value, offset);
  }

  static Future<ParsedGameData?> parseFile(
    File file, {
    String? userGameId,
    String? matchId,
  }) async {
    try {
      final String content = await file.readAsString();
      final Uint8List data = base64Decode(content.trim());
      return parseData(data, userGameId: userGameId, matchId: matchId);
    } catch (_) {
      return null;
    }
  }

  static ParsedGameData? parseData(
    Uint8List data, {
    String? userGameId,
    String? matchId,
  }) {
    try {
      int cursor = 0;
      int winnerTeamId = 0;
      int loserTeamId = 0;
      int myTeamId = 0;
      // Team ids are 0 or 1, so myTeamId alone can't tell "user is on team
      // 0" apart from "user wasn't found in this file" — track it directly.
      bool foundUser = false;
      List<Map<String, dynamic>> tempPlayers = [];

      while (cursor < data.length - 1 && tempPlayers.length < 10) {
        int startBlock = -1;
        for (int i = cursor; i < data.length - 1; i++) {
          if (data[i] == _Marker.blockStartA &&
              data[i + 1] == _Marker.blockStartB) {
            startBlock = i;
            break;
          }
        }
        if (startBlock == -1) break;
        cursor = startBlock + 2;

        // 1. Items
        List<int> itemIds = [];
        int itemCount = data[cursor];
        cursor += 2;
        for (int k = 0; k < itemCount; k++) {
          if (cursor + 1 >= data.length) break;
          int itemVal = data[cursor] | (data[cursor + 1] << 8);
          if (itemVal > 0) itemIds.add(itemVal);
          cursor += 2;
          while (cursor < data.length && data[cursor] == 0x00) cursor++;
          if (cursor < data.length && data[cursor] == _Marker.kdaBlock) break;
        }

        // 2. KDA Block (01 -> Length -> Tags 02-08)
        int heroId = 0, k = 0, d = 0, a = 0, level = 0, totalGold = 0;
        int kdaTag7 = 0, kdaTag9 = 0;
        if (cursor < data.length && data[cursor] == _Marker.kdaBlock) {
          cursor++;
          var resLen = _rv(data, cursor); // Read and skip the block length
          cursor = resLen.$2;

          while (cursor < data.length) {
            int tag = data[cursor];
            if (tag >= _KdaTag.minTag && tag <= _KdaTag.maxTag) {
              var r = _rv(data, cursor + 1);
              if (tag == _KdaTag.heroId)
                heroId = r.$1;
              else if (tag == _KdaTag.kills)
                k = r.$1;
              else if (tag == _KdaTag.deaths)
                d = r.$1;
              else if (tag == _KdaTag.assists)
                a = r.$1;
              else if (tag == _KdaTag.level)
                level = r.$1;
              else if (tag == _KdaTag.totalGold)
                totalGold = r.$1;
              else if (tag == _KdaTag.unknown7)
                kdaTag7 = r.$1;
              else if (tag == _KdaTag.unknown9)
                kdaTag9 = r.$1;
              cursor = r.$2;
            } else
              break;
          }
        }

        // 3. Nickname Search (Tag 4d)
        String name = "Unknown";
        int ns = cursor;
        while (ns < cursor + 200 && ns < data.length - 2) {
          if (data[ns] == _Marker.nickname) {
            int len = data[ns + 1];
            if (len > 2 && len < 35 && ns + 2 + len <= data.length) {
              try {
                String n = utf8.decode(data.sublist(ns + 2, ns + 2 + len));
                name = n;
                cursor = ns + 2 + len;
                break;
              } catch (_) {}
            }
          }
          ns++;
        }

        // 4. Detailed Fields (ID, Server, Battle Stats)
        String pId = "";
        int srv = 0;
        Map<int, int> f = {};
        Map<int, String> strings = {};
        int fc = cursor;
        while (fc < cursor + 800 && fc < data.length - 1) {
          if (data[fc] == _Marker.playerId) {
            var r = _rv(data, fc + 1);
            if (r.$1 > 1000000) {
              pId = r.$1.toString();
              fc = r.$2;
              continue;
            }
          }
          if (data[fc] == _Marker.field) {
            int fid = data[fc + 1];
            var r = _rv(data, fc + 2);
            f[fid] = r.$1;
            if (fid == _Field.serverId) srv = r.$1;
            fc = r.$2;
            continue;
          }
          if (data[fc] == _Marker.namedString && fc + 2 < data.length) {
            int subId = data[fc + 1];
            int len = data[fc + 2];
            if (fc + 3 + len <= data.length) {
              try {
                strings[subId] = utf8.decode(
                  data.sublist(fc + 3, fc + 3 + len),
                );
                fc = fc + 3 + len;
                continue;
              } catch (_) {}
            }
          }
          if (data[fc] == _Marker.blockEndA &&
              data[fc + 1] == _Marker.blockEndB) {
            fc += 2;
            break;
          }
          fc++;
        }

        int teamId = f[_Field.teamId] ?? 0;
        int pScore = f[_Field.score] ?? 0;
        if (pScore == 1 || pScore == 7) winnerTeamId = teamId;
        if (pScore == 5) loserTeamId = teamId;
        bool isMe = (userGameId != null && pId == userGameId.trim());
        if (isMe) {
          myTeamId = teamId;
          foundUser = true;
        }

        int rid = f[_Field.roleGame] ?? f[_Field.roleSearch] ?? 0;
        String role = 'unknown';
        if (rid == 1)
          role = 'exp';
        else if (rid == 2)
          role = 'mid';
        else if (rid == 3)
          role = 'roam';
        else if (rid == 4)
          role = 'jungle';
        else if (rid == 5)
          role = 'gold';

        int clanId = f[_Field.clanId] ?? 0;
        String clanName = strings[_Field.clanName] ?? '';
        String clanTag = strings[_Field.clanTag] ?? '';
        String facePath = strings[_Field.facePath] ?? '';
        String unknownString71 = strings[_Field.unknownString71] ?? '';

        tempPlayers.add({
          'stats': PlayerStats(
            nickname: name,
            heroId: heroId,
            kda: "$k/$d/$a",
            gold: totalGold.toString(),
            itemIds: itemIds,
            score: f[_Field.score] ?? 0,
            isEnemy: false,
            isUser: isMe,
            role: role,
            spellId: f[_Field.spellId] ?? 0,
            playerId: pId,
            teamId: teamId,
            serverId: srv,
            level: level,
            goldLane: f[_Field.goldLane] ?? 0,
            goldKill: f[_Field.goldKill] ?? 0,
            goldJungle: f[_Field.goldJungle] ?? 0,
            damageHero: f[_Field.damageHero] ?? 0,
            damageTower: f[_Field.damageTower] ?? 0,
            damageTaken: f[_Field.damageTaken] ?? 0,
            heal: (f[_Field.healA] ?? 0) + (f[_Field.healB] ?? 0),
            ccDuration: f[_Field.ccDuration] ?? 0,
            killStreak: f[_Field.killStreak] ?? 0,
            clan: clanId > 0 ? clanId.toString() : "",
            clanName: clanName,
            clanTag: clanTag,
            partyId: f[_Field.partyId] ?? 0,
            flagId: f[_Field.flagId] ?? 0,
            skinId: f[_Field.skinId] ?? 0,
            clanLevel: f[_Field.clanLevel] ?? 0,
            playerPower1: f[_Field.playerPower1] ?? 0,
            playerPower2: f[_Field.playerPower2] ?? 0,
            playerPower3: f[_Field.playerPower3] ?? 0,
            listOrder: f[_Field.listOrder] ?? 0,
            gender: f[_Field.gender] ?? 0,
            facePath: facePath,
            kdaTag7: kdaTag7,
            kdaTag9: kdaTag9,
            unknownField23: f[_Field.unknownField23] ?? 0,
            unknownField26: f[_Field.unknownField26] ?? 0,
            unknownField29: f[_Field.unknownField29] ?? 0,
            unknownField37: f[_Field.unknownField37] ?? 0,
            unknownField43: f[_Field.unknownField43] ?? 0,
            unknownField46: f[_Field.unknownField46] ?? 0,
            unknownField66: f[_Field.unknownField66] ?? 0,
            unknownField68: f[_Field.unknownField68] ?? 0,
            unknownField72: f[_Field.unknownField72] ?? 0,
            unknownField73: f[_Field.unknownField73] ?? 0,
            unknownField78: f[_Field.unknownField78] ?? 0,
            unknownField79: f[_Field.unknownField79] ?? 0,
            unknownField80: f[_Field.unknownField80] ?? 0,
            unknownField81: f[_Field.unknownField81] ?? 0,
            unknownString71: unknownString71,
          ),
        });
        cursor = fc;
      }

      // Infer winner from loser if needed
      if (winnerTeamId == 0 && loserTeamId != 0) {
        for (var p in tempPlayers) {
          int tId = p['stats'].teamId;
          if (tId != loserTeamId) {
            winnerTeamId = tId;
            break;
          }
        }
      }

      // Final Team Splitting
      int refTeam = foundUser
          ? myTeamId
          : (tempPlayers.isNotEmpty ? tempPlayers.first['stats'].teamId : 0);
      List<PlayerStats> finalPlayers = [];
      for (var p in tempPlayers) {
        PlayerStats s = p['stats'];
        finalPlayers.add(s.copyWith(isEnemy: s.teamId != refTeam));
      }

      // Validate 5v5 mode (exactly 10 players, 5 allies and 5 enemies)
      int alliesCount = finalPlayers.where((p) => !p.isEnemy).length;
      int enemiesCount = finalPlayers.where((p) => p.isEnemy).length;
      if (finalPlayers.length != 10 || alliesCount != 5 || enemiesCount != 5) {
        return null;
      }

      // Metadata: Match ID and Precise Duration
      const int digit0 = 0x30; // ASCII '0'
      const int digit9 = 0x39; // ASCII '9'
      const int matchIdDigits = 15;
      String? foundMatchId;
      int durSecs = 0;
      int matchIdPos = -1;
      for (int i = cursor; i <= data.length - matchIdDigits; i++) {
        bool isDigit = true;
        for (int j = 0; j < matchIdDigits; j++) {
          if (data[i + j] < digit0 || data[i + j] > digit9) {
            isDigit = false;
            break;
          }
        }
        if (isDigit) {
          matchIdPos = i;
          int endId = i;
          while (endId < data.length &&
              data[endId] >= digit0 &&
              data[endId] <= digit9) {
            endId++;
          }
          foundMatchId = utf8.decode(data.sublist(i, endId));
          break;
        }
      }

      if (matchIdPos != -1) {
        int gapSearch = cursor;
        while (gapSearch < matchIdPos - 1) {
          if (data[gapSearch] == _Marker.duration) {
            var res = _rv(data, gapSearch + 1);
            int val = res.$1;
            if (val > 300000 && val < 4000000) {
              durSecs = val ~/ 1000;
              break;
            }
          }
          gapSearch++;
        }
      }

      var (endTs, _) = _rv(data, 2);
      DateTime et = DateTime.fromMillisecondsSinceEpoch(endTs * 1000);
      DateTime st = durSecs > 0 ? et.subtract(Duration(seconds: durSecs)) : et;
      String formattedDuration = "00:00";
      if (durSecs > 0) {
        int mins = durSecs ~/ 60;
        int secs = durSecs % 60;
        formattedDuration =
            "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
      }

      PlayerStats? m;
      try {
        m = finalPlayers.firstWhere((p) => p.isUser);
      } catch (_) {
        m = null;
      }

      return ParsedGameData(
        game: GameStats(
          matchId: foundMatchId ?? matchId ?? "",
          result: (foundUser && myTeamId == winnerTeamId)
              ? 'VICTORY'
              : 'DEFEAT',
          heroId: m?.heroId ?? 0,
          kda: m?.kda ?? "0/0/0",
          itemIds: m?.itemIds ?? [],
          score: m?.score ?? 0,
          role: m?.role ?? 'unknown',
          spellId: m?.spellId ?? 0,
          players: finalPlayers.map((p) => p.nickname).join(', '),
          date: st,
          endDate: et,
          duration: formattedDuration,
        ),
        players: finalPlayers,
      );
    } catch (_) {
      return null;
    }
  }
}
