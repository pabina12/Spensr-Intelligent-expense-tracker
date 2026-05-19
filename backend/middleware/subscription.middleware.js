const {
  canUseAI,
  canUseVoice,
  canUseExport,
  canUseAnalytics,
  canUseAlerts,
  upgradePrompt,
  isActive,
  featuresForPlan,
} = require('../utils/subscription');

function _deny(res, user, featureName) {
  const prompt = upgradePrompt(user);
  return res.status(402).json({
    ok:      false,
    upgrade: true,
    feature: featureName,
    message: prompt.message,
  });
}

function debugFeatureCheck(req, featureName, canUse) {
  console.log(`[Feature Check] ${featureName}`, {
    userId:    req.user?._id,
    plan:      req.user?.plan,
    isActive:  isActive(req.user),
    features:  featuresForPlan(req.user?.plan),
    canUse,
  });
}

function requireAI(req, res, next) {
  const canUse = canUseAI(req.user);
  debugFeatureCheck(req, 'AI', canUse);
  if (canUse) return next();
  return _deny(res, req.user, 'AI');
}

function requireVoice(req, res, next) {
  const canUse = canUseVoice(req.user);
  debugFeatureCheck(req, 'Voice', canUse);
  if (canUse) return next();
  return _deny(res, req.user, 'Voice');
}

function requireExport(req, res, next) {
  const canUse = canUseExport(req.user);
  debugFeatureCheck(req, 'Export', canUse);
  if (canUse) return next();
  return _deny(res, req.user, 'Export');
}

function requireAnalytics(req, res, next) {
  const canUse = canUseAnalytics(req.user);
  debugFeatureCheck(req, 'Analytics', canUse);
  if (canUse) return next();
  return _deny(res, req.user, 'Analytics');
}

function requireAlerts(req, res, next) {
  const canUse = canUseAlerts(req.user);
  debugFeatureCheck(req, 'Alerts', canUse);
  if (canUse) return next();
  return _deny(res, req.user, 'Alerts');
}

module.exports = { requireAI, requireVoice, requireExport, requireAnalytics, requireAlerts };