
exports.activatePremium = async (req, res) => {
  const { email, plan } = req.body;

  try {
    // 1. Update user to Premium in MongoDB
    const user = await User.findOneAndUpdate(
      { email: email },
      { isPremium: true, currentPlan: plan },
      { new: true }
    );

    // 2. Trigger the Push Notification
    if (user && user.fcmToken) {
      await sendNotification({
        token: user.fcmToken, // Use 'token' instead of 'topic' for individual device
        title: "💎 Premium Active!",
        body: `Welcome to the ${plan} club! You now have full access to Spensr.`
      });
    }

    res.status(200).json({ success: true });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
};