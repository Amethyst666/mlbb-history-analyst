class PlayerStats {
  final int? id;
  final String nickname;
  final int heroId;
  final String kda;
  final String gold;
  final List<int> itemIds;
  final int score;
  final bool isEnemy;
  final bool isUser;
  final String role;
  final int spellId;
  final int? gameId;
  final int? profileId;
  final String? playerId;
  final int teamId;
  final int serverId;

  final int level;
  final int goldLane;
  final int goldKill;
  final int goldTower;
  final int goldJungle;

  final int damageHero;
  final int damageTower;
  final int damageTaken;
  final int heal;
  final int ccDuration;
  final int killStreak;

  final String clan;
  final String clanName;
  final String clanTag;
  final int partyId;
  final int flagId;
  final int skinId;
  final int clanLevel;

  // Unidentified fields, under investigation -- see history_parser.dart.
  final int playerPower1;
  final int playerPower2;
  final int playerPower3;

  // Reasonably confirmed but not surfaced in the UI yet.
  final int listOrder; // position in the 10-player roster, 1-5
  final int gender; // 0=unset, 1=male, 2=female
  final String facePath; // relative avatar path, e.g. "dist/face/<server>/..."

  // Read from the compact KDA block (tags 0x07/0x09); meaning unconfirmed.
  final int kdaTag7;
  final int kdaTag9;

  // Fully unidentified 0x0f fields, kept in case a pattern emerges later.
  final int unknownField23;
  final int unknownField26;
  final int unknownField29;
  final int unknownField37;
  final int unknownField43;
  final int unknownField46;
  final int unknownField66;
  final int unknownField68;
  final int unknownField72;
  final int unknownField73;
  final int unknownField78;
  final int unknownField79;
  final int unknownField80;
  final int unknownField81;
  final String unknownString71; // 0x4f sub-id 71, always empty so far

  PlayerStats({
    this.id,
    required this.nickname,
    required this.heroId,
    required this.kda,
    required this.gold,
    required this.itemIds,
    required this.score,
    required this.isEnemy,
    required this.isUser,
    this.role = 'unknown',
    this.spellId = 0,
    this.gameId,
    this.profileId,
    this.playerId,
    this.teamId = 0,
    this.serverId = 0,
    this.level = 0,
    this.goldLane = 0,
    this.goldKill = 0,
    this.goldTower = 0,
    this.goldJungle = 0,
    this.damageHero = 0,
    this.damageTower = 0,
    this.damageTaken = 0,
    this.heal = 0,
    this.ccDuration = 0,
    this.killStreak = 0,
    this.clan = '',
    this.clanName = '',
    this.clanTag = '',
    this.partyId = 0,
    this.flagId = 0,
    this.skinId = 0,
    this.clanLevel = 0,
    this.playerPower1 = 0,
    this.playerPower2 = 0,
    this.playerPower3 = 0,
    this.listOrder = 0,
    this.gender = 0,
    this.facePath = '',
    this.kdaTag7 = 0,
    this.kdaTag9 = 0,
    this.unknownField23 = 0,
    this.unknownField26 = 0,
    this.unknownField29 = 0,
    this.unknownField37 = 0,
    this.unknownField43 = 0,
    this.unknownField46 = 0,
    this.unknownField66 = 0,
    this.unknownField68 = 0,
    this.unknownField72 = 0,
    this.unknownField73 = 0,
    this.unknownField78 = 0,
    this.unknownField79 = 0,
    this.unknownField80 = 0,
    this.unknownField81 = 0,
    this.unknownString71 = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nickname': nickname,
      'hero': heroId.toString(),
      'kda': kda,
      'gold': gold,
      'items': itemIds.join(','),
      'score': score,
      'is_enemy': isEnemy ? 1 : 0,
      'is_user': isUser ? 1 : 0,
      'role': role,
      'spell': spellId.toString(),
      'game_id': gameId,
      'profile_id': profileId,
      'server_id': serverId,
      'level': level,
      'gold_lane': goldLane,
      'gold_kill': goldKill,
      'gold_jungle': goldJungle,
      'damage_hero': damageHero,
      'damage_tower': damageTower,
      'damage_taken': damageTaken,
      'heal': heal,
      'cc_duration': ccDuration,
      'kill_streak': killStreak,
      'clan': clan,
      'clan_name': clanName,
      'clan_tag': clanTag,
      'party_id': partyId,
      'flag_id': flagId,
      'skin_id': skinId,
      'clan_level': clanLevel,
      'player_power_1': playerPower1,
      'player_power_2': playerPower2,
      'player_power_3': playerPower3,
      'list_order': listOrder,
      'gender': gender,
      'face_path': facePath,
      'kda_tag_7': kdaTag7,
      'kda_tag_9': kdaTag9,
      'unknown_field_23': unknownField23,
      'unknown_field_26': unknownField26,
      'unknown_field_29': unknownField29,
      'unknown_field_37': unknownField37,
      'unknown_field_43': unknownField43,
      'unknown_field_46': unknownField46,
      'unknown_field_66': unknownField66,
      'unknown_field_68': unknownField68,
      'unknown_field_72': unknownField72,
      'unknown_field_73': unknownField73,
      'unknown_field_78': unknownField78,
      'unknown_field_79': unknownField79,
      'unknown_field_80': unknownField80,
      'unknown_field_81': unknownField81,
      'unknown_string_71': unknownString71,
    };
  }

  factory PlayerStats.fromMap(Map<String, dynamic> map) {
    List<int> parsedItems = [];
    if (map['items'] != null && map['items'].toString().isNotEmpty) {
      parsedItems = map['items']
          .toString()
          .split(',')
          .map((e) => int.tryParse(e) ?? 0)
          .where((e) => e != 0)
          .toList();
    }

    int parsedScore = 0;
    if (map['score'] is int) {
      parsedScore = map['score'];
    } else if (map['score'] != null) {
      parsedScore = double.tryParse(map['score'].toString())?.toInt() ?? 0;
    }

    return PlayerStats(
      id: map['id'],
      nickname: map['nickname'] ?? '',
      heroId: int.tryParse(map['hero'] ?? '0') ?? 0,
      kda: map['kda'] ?? '0/0/0',
      gold: map['gold'] ?? '0',
      itemIds: parsedItems,
      score: parsedScore,
      isEnemy: map['is_enemy'] == 1,
      isUser: map['is_user'] == 1,
      role: map['role'] ?? 'unknown',
      spellId: int.tryParse(map['spell'] ?? '0') ?? 0,
      gameId: map['game_id'],
      profileId: map['profile_id'],
      serverId: map['server_id'] ?? 0,
      level: map['level'] ?? 0,
      goldLane: map['gold_lane'] ?? 0,
      goldKill: map['gold_kill'] ?? 0,
      goldJungle: map['gold_jungle'] ?? 0,
      damageHero: map['damage_hero'] ?? 0,
      damageTower: map['damage_tower'] ?? 0,
      damageTaken: map['damage_taken'] ?? 0,
      heal: map['heal'] ?? 0,
      ccDuration: map['cc_duration'] ?? 0,
      killStreak: map['kill_streak'] ?? 0,
      clan: map['clan'] ?? '',
      clanName: map['clan_name'] ?? '',
      clanTag: map['clan_tag'] ?? '',
      partyId: map['party_id'] ?? 0,
      flagId: map['flag_id'] ?? 0,
      skinId: map['skin_id'] ?? 0,
      clanLevel: map['clan_level'] ?? 0,
      playerPower1: map['player_power_1'] ?? 0,
      playerPower2: map['player_power_2'] ?? 0,
      playerPower3: map['player_power_3'] ?? 0,
      listOrder: map['list_order'] ?? 0,
      gender: map['gender'] ?? 0,
      facePath: map['face_path'] ?? '',
      kdaTag7: map['kda_tag_7'] ?? 0,
      kdaTag9: map['kda_tag_9'] ?? 0,
      unknownField23: map['unknown_field_23'] ?? 0,
      unknownField26: map['unknown_field_26'] ?? 0,
      unknownField29: map['unknown_field_29'] ?? 0,
      unknownField37: map['unknown_field_37'] ?? 0,
      unknownField43: map['unknown_field_43'] ?? 0,
      unknownField46: map['unknown_field_46'] ?? 0,
      unknownField66: map['unknown_field_66'] ?? 0,
      unknownField68: map['unknown_field_68'] ?? 0,
      unknownField72: map['unknown_field_72'] ?? 0,
      unknownField73: map['unknown_field_73'] ?? 0,
      unknownField78: map['unknown_field_78'] ?? 0,
      unknownField79: map['unknown_field_79'] ?? 0,
      unknownField80: map['unknown_field_80'] ?? 0,
      unknownField81: map['unknown_field_81'] ?? 0,
      unknownString71: map['unknown_string_71'] ?? '',
      playerId: map['playerId'],
    );
  }

  PlayerStats copyWith({
    int? id,
    String? nickname,
    int? heroId,
    String? kda,
    String? gold,
    List<int>? itemIds,
    int? score,
    bool? isEnemy,
    bool? isUser,
    String? role,
    int? spellId,
    int? gameId,
    int? profileId,
    String? playerId,
    int? teamId,
    int? serverId,
    int? level,
    int? goldLane,
    int? goldKill,
    int? goldJungle,
    int? damageHero,
    int? damageTower,
    int? damageTaken,
    int? heal,
    int? ccDuration,
    int? killStreak,
    String? clan,
    String? clanName,
    String? clanTag,
    int? partyId,
    int? flagId,
    int? skinId,
    int? clanLevel,
    int? playerPower1,
    int? playerPower2,
    int? playerPower3,
    int? listOrder,
    int? gender,
    String? facePath,
    int? kdaTag7,
    int? kdaTag9,
    int? unknownField23,
    int? unknownField26,
    int? unknownField29,
    int? unknownField37,
    int? unknownField43,
    int? unknownField46,
    int? unknownField66,
    int? unknownField68,
    int? unknownField72,
    int? unknownField73,
    int? unknownField78,
    int? unknownField79,
    int? unknownField80,
    int? unknownField81,
    String? unknownString71,
  }) {
    return PlayerStats(
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      heroId: heroId ?? this.heroId,
      kda: kda ?? this.kda,
      gold: gold ?? this.gold,
      itemIds: itemIds ?? this.itemIds,
      score: score ?? this.score,
      isEnemy: isEnemy ?? this.isEnemy,
      isUser: isUser ?? this.isUser,
      role: role ?? this.role,
      spellId: spellId ?? this.spellId,
      gameId: gameId ?? this.gameId,
      profileId: profileId ?? this.profileId,
      playerId: playerId ?? this.playerId,
      teamId: teamId ?? this.teamId,
      serverId: serverId ?? this.serverId,
      level: level ?? this.level,
      goldLane: goldLane ?? this.goldLane,
      goldKill: goldKill ?? this.goldKill,
      goldJungle: goldJungle ?? this.goldJungle,
      damageHero: damageHero ?? this.damageHero,
      damageTower: damageTower ?? this.damageTower,
      damageTaken: damageTaken ?? this.damageTaken,
      heal: heal ?? this.heal,
      ccDuration: ccDuration ?? this.ccDuration,
      killStreak: killStreak ?? this.killStreak,
      clan: clan ?? this.clan,
      clanName: clanName ?? this.clanName,
      clanTag: clanTag ?? this.clanTag,
      partyId: partyId ?? this.partyId,
      flagId: flagId ?? this.flagId,
      skinId: skinId ?? this.skinId,
      clanLevel: clanLevel ?? this.clanLevel,
      playerPower1: playerPower1 ?? this.playerPower1,
      playerPower2: playerPower2 ?? this.playerPower2,
      playerPower3: playerPower3 ?? this.playerPower3,
      listOrder: listOrder ?? this.listOrder,
      gender: gender ?? this.gender,
      facePath: facePath ?? this.facePath,
      kdaTag7: kdaTag7 ?? this.kdaTag7,
      kdaTag9: kdaTag9 ?? this.kdaTag9,
      unknownField23: unknownField23 ?? this.unknownField23,
      unknownField26: unknownField26 ?? this.unknownField26,
      unknownField29: unknownField29 ?? this.unknownField29,
      unknownField37: unknownField37 ?? this.unknownField37,
      unknownField43: unknownField43 ?? this.unknownField43,
      unknownField46: unknownField46 ?? this.unknownField46,
      unknownField66: unknownField66 ?? this.unknownField66,
      unknownField68: unknownField68 ?? this.unknownField68,
      unknownField72: unknownField72 ?? this.unknownField72,
      unknownField73: unknownField73 ?? this.unknownField73,
      unknownField78: unknownField78 ?? this.unknownField78,
      unknownField79: unknownField79 ?? this.unknownField79,
      unknownField80: unknownField80 ?? this.unknownField80,
      unknownField81: unknownField81 ?? this.unknownField81,
      unknownString71: unknownString71 ?? this.unknownString71,
    );
  }
}
