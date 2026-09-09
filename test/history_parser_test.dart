import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mlbb_history_analyst/utils/history_parser.dart';

// Synthetic FightHistory-format match: 5 allies (incl. the test user, on
// team 0) vs 5 enemies. Built to match the byte layout HistoryParser expects
// -- no real player data. Regenerate with a local generator script if the
// binary format ever needs to change.
const String kSyntheticMatchB64 =
    'ESKA4s+qBgAAAHBQBgDnGdgP1g/ZD8QXxRcBAQJYAwcEAgUJBg8IyExNCFRlc3RVc2VyDoetSw8PtJwBDxG8MA8SAQ8T0IYDDxS4Fw8VwLgCDxYADx608yEPIomv5NwDDyYDD0wDD00DD1JkD1OIJw9UAA9VAA9W0A8PV7gXDxAHDyjhRA9LDA8p9gEPKlgPLbAJX1hwUAIA/RHUDwEBAgoDAwQEBQUGDgjYNk0FQWxseTIOjtGHAQ8PvpwBDxHxLg8SAg8TsOoBDxToBw8VuJECDxYADx4ADyKJr+TcAw8mAQ9MAQ9NAQ9SAA9T6AcPVAAPVQAPVrAJD1fEE19YcFACAIASpxgBAQIZAwUEAwUGBg4IzDpNBUFsbHkzDtW5ywEPD8icAQ8R8S4PEgIPE8C4Ag8U3AsPFeiBAg8WAA8eAA8iksP90wEPJgIPTAIPTQIPUgAPU9APD1QAD1UAD1bcCw9XqBRfWHBQAgDrG6gYAQECIgMBBAUFDAYNCLgwTQVBbGx5NA6coo8CDw/6nAEPEfEuDxICDxOYdQ8U9AMPFcjfAg8WAA8eAA8iksP90wEPJgAPTAQPTQQPUtwLD1O4Fw9U0IYDD1XoBw9WoAYPV/QDX1hwUAIA2A+BEgEBAjwDBAQGBQcGDwjgRE0FQWxseTUO44rTAg8PhJ0BDxHxLg8SAw8T4NQDDxTAPg8VsOoBDxYADx4ADyK9vIQ1DyYED0wFD00FD1IyD1MAD1QAD1UAD1bADA9XoB9fWHBQAQCAEgEBAkwDAgQIBQMGDAjwLk0GRW5lbXkxDqrzlgMPD7ScAQ8RvDAPEgUPE6jDAQ8UyAEPFdCGAw8WAQ8eAA8i58n28gIPJgAPTAIPTQIPUgAPU+gHD1QAD1UAD1b0Aw9X0A9fWHBQAQDeGgEBAgMDAQQHBQIGCwiIJ00GRW5lbXkyDvHb2gMPD76cAQ8RvDAPEgQPE5h1DxQADxWA9wIPFgEPHgAPIufJ9vICDyYAD0wED00ED1KgBg9T9AMPVAAPVQAPVpADD1ewCV9YcFABAP0RAQECLQMDBAYFBAYNCNQvTQZFbmVteTMOuMSeBA8PyJwBDxG8MA8SBA8T4NoBDxToBw8VkMgCDxYBDx4ADyLfofKeAQ8mAQ9MAQ9NAQ9SAA9ToAYPVAAPVQAPVoQHD1fgEl9YcFABAM0bAQECfQMABAkFAQYKCJQjTQZFbmVteTQO/6ziBA8P0pwBDxG8MA8SBA8TkE4PFAAPFaCWAw8WAQ8eAA8i36HyngEPJgAPTAMPTQMPUmQPU8gBD1Sw6gEPVdAPD1bIAQ9XhAdfWHBQAQD+EQEBAg0DBgQFBQUGDgigOE0GRW5lbXk1DrXTPQ8P3JwBDxG8MA8SAw8TyN8CDxSsGw8V2LACDxYBDx4ADyLt0O2IAg8mAg9MBQ9NBQ9SAA9TZA9UAA9VAA9WzAgPV4AZX1gEoPc2/zk5OTg4ODc3NzY2NjU1Naqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqo=';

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

    final enemy1 = parsed.players.firstWhere((p) => p.nickname == 'Enemy1');
    expect(enemy1.isEnemy, true);
    expect(enemy1.teamId, 1);

    expect(parsed.players.where((p) => !p.isEnemy).length, 5);
    expect(parsed.players.where((p) => p.isEnemy).length, 5);
  });
}
