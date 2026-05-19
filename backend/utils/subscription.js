const MS_PER_DAY = 24 * 60 * 60 * 1000;

const PLAN_FEATURES = {
  free:      { aiAccess: false, unlimitedVoice: false, alerts: false, analytics: false, export: false },
  trial:     { aiAccess: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: true  },
  monthly:   { aiAccess: true,  unlimitedVoice: true,  alerts: true,  analytics: false, export: false },
  elite:     { aiAccess: true,  unlimitedVoice: true,  alerts: true,  analytics: false, export: false },
  quarterly: { aiAccess: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: false },
  royal:     { aiAccess: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: false },
  lifetime:  { aiAccess: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: true  },
  unlimited: { aiAccess: true,  unlimitedVoice: true,  alerts: true,  analytics: true,  export: true  },
};

const FREE_FEATURES = PLAN_FEATURES.free;

function isActive(user) {
  if (!user || user.plan === 'free') return false;
  if (!user.planExpiryDate) return true;
  return new Date() < new Date(user.planExpiryDate);
}

function featuresForPlan(planKey) {
  const key = String(planKey || '').toLowerCase();
  return PLAN_FEATURES[key] ?? FREE_FEATURES;
}

function _hasFeature(user, flag) {
  if (!user || !isActive(user)) return false;
  return featuresForPlan(user.plan)[flag] ?? false;
}

function canUseAI(user)        { return _hasFeature(user, 'aiAccess'); }
function canUseExport(user)    { return _hasFeature(user, 'export'); }
function canUseAnalytics(user) { return _hasFeature(user, 'analytics'); }
function canUseAlerts(user)    { return _hasFeature(user, 'alerts'); }

function canUseVoice(user) {
  if (!user) return false;
  if (_hasFeature(user, 'unlimitedVoice')) return true;
  const used  = user.usage?.voiceCallsThisPeriod ?? 0;
  const limit = user.usage?.voiceLimitPerMonth   ?? 0;
  return used < limit;
}

function remainingDays(user) {
  if (!user?.planExpiryDate) return 0;
  const diff = new Date(user.planExpiryDate) - new Date();
  return Math.max(0, Math.ceil(diff / MS_PER_DAY));
}

function incrementVoiceUsage(user, amount = 1) {
  user.usage = user.usage || {};
  user.usage.voiceCallsThisPeriod = (user.usage.voiceCallsThisPeriod || 0) + amount;
  return user.save();
}

function incrementAiUsage(user, amount = 1) {
  user.usage = user.usage || {};
  user.usage.aiCallsThisPeriod = (user.usage.aiCallsThisPeriod || 0) + amount;
  return user.save();
}

function upgradePrompt(user) {
  if (!user) {
    return { upgrade: true, message: 'Please subscribe to access this feature.' };
  }
  if (isActive(user)) {
    return {
      upgrade: true,
      message: `Your ${user.plan} plan does not include this feature. Upgrade to access it.`,
    };
  }
  const message = user.plan === 'trial'
    ? 'Your trial has ended. Upgrade to continue full access.'
    : 'This feature requires a premium plan. Upgrade to access.';
  return { upgrade: true, message };
}

module.exports = {
  isActive,
  featuresForPlan,
  remainingDays,
  canUseAI,
  canUseVoice,
  canUseExport,
  canUseAnalytics,
  canUseAlerts,
  incrementVoiceUsage,
  incrementAiUsage,
  upgradePrompt,
};