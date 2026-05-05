class CoinReward {
  final String id;
  final String name;
  final int coinsRequired;
  final String description;
  final String type; // 'voucher', 'merchandise', 'event_ticket', 'perk'
  final String? value; // e.g., "10%", "$5", "Free Entry"

  CoinReward({
    required this.id,
    required this.name,
    required this.coinsRequired,
    required this.description,
    required this.type,
    this.value,
  });
}

class WheelReward {
  final String id;
  final String name;
  final int coinsReward;
  final String rarity; // 'common', 'uncommon', 'rare', 'legendary'
  final double probability;

  WheelReward({
    required this.id,
    required this.name,
    required this.coinsReward,
    required this.rarity,
    required this.probability,
  });
}
