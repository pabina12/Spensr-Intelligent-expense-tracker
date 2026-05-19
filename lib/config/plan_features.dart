class PlanFeatures {
  final bool ai;
  final bool unlimitedVoice;
  final bool alerts;
  final bool analytics;
  final bool export;

  const PlanFeatures({
    required this.ai,
    required this.unlimitedVoice,
    required this.alerts,
    required this.analytics,
    required this.export,
  });

  factory PlanFeatures.fromPlanKey(String planKey) {
    switch (planKey.toLowerCase()) {
      case 'trial':
        return const PlanFeatures(ai: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: true);
      case 'monthly':
      case 'elite':
        return const PlanFeatures(ai: true,  unlimitedVoice: true,  alerts: true,  analytics: false, export: false);
      case 'quarterly':
      case 'royal':
        return const PlanFeatures(ai: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: false);
      case 'lifetime':
      case 'unlimited':
        return const PlanFeatures(ai: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: true);
      default:
        return const PlanFeatures(ai: false, unlimitedVoice: false, alerts: false, analytics: false, export: false);
    }
  }

  factory PlanFeatures.fromProfile({
    required String planKey,
    required bool isPremium,
  }) {
    if (!isPremium) {
      return const PlanFeatures(ai: false, unlimitedVoice: false, alerts: false, analytics: false, export: false);
    }
    return PlanFeatures.fromPlanKey(planKey);
  }
}