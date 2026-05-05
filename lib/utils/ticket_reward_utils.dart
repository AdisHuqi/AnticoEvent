import '../models/event.dart';
import '../models/reward.dart';
import '../services/reward_service_backend.dart';

String ticketRewardText(Reward reward) =>
    '${reward.name} ${reward.description}'.toLowerCase();

bool isTicketReward(Reward reward) {
  if (reward.type == RewardType.freeTicket ||
      reward.type == RewardType.voucher ||
      reward.type == RewardType.vipPass) {
    return true;
  }

  final text = ticketRewardText(reward);
  return text.contains('ticket') ||
      text.contains('event') ||
      text.contains('cinema') ||
      text.contains('movie') ||
      text.contains('stadium') ||
      text.contains('sports') ||
      text.contains('festival') ||
      text.contains('concert');
}

bool isVipTicketReward(Reward reward) {
  if (reward.type == RewardType.vipPass) {
    return true;
  }

  return ticketRewardText(reward).contains('vip');
}

bool isSingleFreeTicketReward(Reward reward) {
  return reward.type == RewardType.freeTicket || isVipTicketReward(reward);
}

double ticketDiscountPercent(Reward reward) {
  if (reward.type == RewardType.freeTicket) {
    return 100;
  }
  if (reward.type == RewardType.voucher || reward.type == RewardType.discount) {
    return reward.value.clamp(0, 100).toDouble();
  }
  return 0;
}

EventType? preferredRewardEventType(Reward reward) {
  final text = ticketRewardText(reward);
  if (text.contains('cinema') || text.contains('movie')) {
    return EventType.cinema;
  }
  if (text.contains('stadium') ||
      text.contains('sport') ||
      text.contains('match')) {
    return EventType.sports;
  }
  if (text.contains('festival') ||
      text.contains('concert') ||
      text.contains('music')) {
    return EventType.festival;
  }
  return null;
}

bool canUseTicketReward({
  required Reward reward,
  required Event event,
  required bool vipSelection,
}) {
  if (!reward.isValid || !isTicketReward(reward)) {
    return false;
  }

  final preferredType = preferredRewardEventType(reward);
  if (preferredType != null && preferredType != event.eventType) {
    return false;
  }

  if (isVipTicketReward(reward) && !vipSelection) {
    return false;
  }

  return true;
}

Future<void> consumeTicketReward(Reward reward) async {
  if (reward.origin == RewardOrigin.shop) {
    await RewardServiceBackend.consumeUserReward(reward.id);
    return;
  }

  if (reward.origin == RewardOrigin.wheel) {
    await RewardServiceBackend.consumeWheelReward(reward.id);
  }
}
