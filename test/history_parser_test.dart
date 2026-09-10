import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mlbb_history_analyst/utils/history_parser.dart';

// Synthetic FightHistory-format match: 5 allies (incl. the test user, on
// team 0) vs 5 enemies. Built to match the byte layout HistoryParser expects
// -- no real player data. Regenerate with a local generator script if the
// binary format ever needs to change.
const String kSyntheticMatchB64 =
    'ESKA4s+qBgAAAHBQBgDnGdgP1g/ZD8QXxRcBAQJYAwcEAgUJBg8IyEwHgEsJAk0IVGVzdFVzZXIOh61LDw+0nAEPEbwwDxIBDxPQhgMPFLgXDxXAuAIPFgAPHrTzIQ8iia/k3AMPJgMPTAMPTQMPUmQPU4gnD1QAD1UAD1bQDw9XuBcPEAcPKOFED0sMDyn2AQ8qWA8tsAkPGAEPIwEPFwsPGmoPHQwPJaycAQ8rkwEPLgEPQjYPRA0PSA4PSWcPTg8PTxAPUBEPUQJPHw5UZXN0IENsYW4gTmFtZU8gA1RDTk8bIWRpc3QvZmFjZS82MjA0LzEvMi8zX25ld190ZXN0LmpwZ09HB3Byb2JlNzFfWHBQAgD9EdQPAQECCgMDBAQFBQYOCNg2TQVBbGx5Mg6O0YcBDw++nAEPEfEuDxICDxOw6gEPFOgHDxW4kQIPFgAPHgAPIomv5NwDDyYBD0wBD00BD1IAD1PoBw9UAA9VAA9WsAkPV8QTX1hwUAIAgBKnGAEBAhkDBQQDBQYGDgjMOk0FQWxseTMO1bnLAQ8PyJwBDxHxLg8SAg8TwLgCDxTcCw8V6IECDxYADx4ADyKSw/3TAQ8mAg9MAg9NAg9SAA9T0A8PVAAPVQAPVtwLD1eoFF9YcFACAOsbqBgBAQIiAwEEBQUMBg0IuDBNBUFsbHk0DpyijwIPD/qcAQ8R8S4PEgIPE5h1DxT0Aw8VyN8CDxYADx4ADyKSw/3TAQ8mAA9MBA9NBA9S3AsPU7gXD1TQhgMPVegHD1agBg9X9ANfWHBQAgDYD4ESAQECPAMEBAYFBwYPCOBETQVBbGx5NQ7jitMCDw+EnQEPEfEuDxIDDxPg1AMPFMA+DxWw6gEPFgAPHgAPIr28hDUPJgQPTAUPTQUPUjIPUwAPVAAPVQAPVsAMD1egH19YcFABAIASAQECTAMCBAgFAwYMCPAuTQZFbmVteTEOqvOWAw8PtJwBDxG8MA8SBQ8TqMMBDxTIAQ8V0IYDDxYBDx4ADyLnyfbyAg8mAA9MAg9NAg9SAA9T6AcPVAAPVQAPVvQDD1fQD19YcFABAN4aAQECAwMBBAcFAgYLCIgnTQZFbmVteTIO8dvaAw8PvpwBDxG8MA8SBA8TmHUPFAAPFYD3Ag8WAQ8eAA8i58n28gIPJgAPTAQPTQQPUqAGD1P0Aw9UAA9VAA9WkAMPV7AJX1hwUAEA/REBAQItAwMEBgUEBg0I1C9NBkVuZW15Mw64xJ4EDw/InAEPEbwwDxIEDxPg2gEPFOgHDxWQyAIPFgEPHgAPIt+h8p4BDyYBD0wBD00BD1IAD1OgBg9UAA9VAA9WhAcPV+ASX1hwUAEAzRsBAQJ9AwAECQUBBgoIlCNNBkVuZW15NA7/rOIEDw/SnAEPEbwwDxIEDxOQTg8UAA8VoJYDDxYBDx4ADyLfofKeAQ8mAA9MAw9NAw9SZA9TyAEPVLDqAQ9V0A8PVsgBD1eEB19YcFABAP4RAQECDQMGBAUFBQYOCKA4TQZFbmVteTUOtdM9Dw/cnAEPEbwwDxIDDxPI3wIPFKwbDxXYsAIPFgEPHgAPIu3Q7YgCDyYCD0wFD00FD1IAD1NkD1QAD1UAD1bMCA9XgBlfWASg9zb/OTk5ODg4Nzc3NjY2NTU1qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqg==';

void main() {
  test('parses a full 5v5 match: teams, KDA, clan, victory on team 0', () {
    final data = base64Decode(kSyntheticMatchB64);
    final parsed = HistoryParser.parseData(data, userGameId: '1234567');

    expect(parsed, isNotNull);
    expect(parsed!.players.length, 10);
    expect(parsed.game.matchId, '999888777666555');
    expect(parsed.game.duration, '15:00');

    // Regression: the user's team is 0, which used to be indistinguishable
    // from "user not found" and always reported as a loss.
    expect(parsed.game.result, 'VICTORY');

    final user = parsed.players.firstWhere((p) => p.isUser);
    expect(user.nickname, 'TestUser');
    expect(user.heroId, 88);
    expect(user.kda, '7/2/9');
    expect(user.gold, '9800');
    expect(user.clan, '555444');
    expect(user.isEnemy, false);
    expect(user.role, 'roam');
    expect(user.partyId, 999888777);
    expect(user.serverId, 6204);
    expect(user.flagId, 7);
    expect(user.skinId, 8801);
    expect(user.clanLevel, 12);
    expect(user.playerPower1, 246);
    expect(user.playerPower2, 88);
    expect(user.playerPower3, 1200);
    expect(user.clanName, 'Test Clan Name');
    expect(user.clanTag, 'TCN');
    expect(user.kdaTag7, 9600);
    expect(user.kdaTag9, 2);
    expect(user.listOrder, 1);
    expect(user.gender, 1);
    expect(user.facePath, 'dist/face/6204/1/2/3_new_test.jpg');
    expect(user.unknownString71, 'probe71');
    expect(user.unknownField23, 11);
    expect(user.unknownField26, 106);
    expect(user.unknownField29, 12);
    expect(user.unknownField37, 20012);
    expect(user.unknownField43, 147);
    expect(user.unknownField46, 1);
    expect(user.unknownField66, 54);
    expect(user.unknownField68, 13);
    expect(user.unknownField72, 14);
    expect(user.unknownField73, 103);
    expect(user.unknownField78, 15);
    expect(user.unknownField79, 16);
    expect(user.unknownField80, 17);
    expect(user.unknownField81, 2);

    // clanId of 0 in the raw data means "no clan", not "clan #0".
    final ally2 = parsed.players.firstWhere((p) => p.nickname == 'Ally2');
    expect(ally2.clan, '');
    expect(ally2.isEnemy, false);
    expect(ally2.flagId, 0);
    expect(ally2.skinId, 0);
    expect(ally2.clanLevel, 0);
    expect(ally2.playerPower1, 0);
    expect(ally2.playerPower2, 0);
    expect(ally2.playerPower3, 0);
    expect(ally2.clanName, '');
    expect(ally2.clanTag, '');

    final enemy1 = parsed.players.firstWhere((p) => p.nickname == 'Enemy1');
    expect(enemy1.isEnemy, true);
    expect(enemy1.teamId, 1);

    expect(parsed.players.where((p) => !p.isEnemy).length, 5);
    expect(parsed.players.where((p) => p.isEnemy).length, 5);
  });
}
