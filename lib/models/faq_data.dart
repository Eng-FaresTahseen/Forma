import '../core/config/plan_labels.dart';

class FaqItem {
  final String category;
  final String question;
  final String answer;
  const FaqItem(this.category, this.question, this.answer);
}

/// Help & FAQ content. Local on purpose: it needs no server and works offline.
/// Every answer describes behaviour that exists today (see BACKEND_API.md).
/// Numbers that the server can change (daily limits, price) are NOT written
/// here: "Plans and usage" shows the real ones.
final List<FaqItem> kFaqItems = [
  const FaqItem(
    'Shafeq',
    'What can Shafeq do?',
    'Ask about your workouts, meals and progress. Shafeq, Forma\'s personal fitness coach, reads your profile, plan, targets, recent workouts, meals and weight to answer. It gives general guidance, not medical advice.',
  ),
  const FaqItem(
    'Shafeq',
    'What does "Safety check applied" mean?',
    'Every message and answer goes through a safety check on our server. Sensitive topics get a fixed, careful answer, and advice that would be unsafe (for example very low calories or very fast weight loss) is corrected before you see it.',
  ),
  const FaqItem(
    'Shafeq',
    'What is the daily AI allowance?',
    'Shafeq and meal estimates share a daily allowance per person. Open Plans and usage to see how much is left and when it resets. When it is used up, Shafeq pauses until the reset.',
  ),
  const FaqItem(
    'Shafeq',
    'I reached my daily limit. What can I do?',
    'Wait for the reset time shown in Shafeq\'s chat, upgrade to ${PlanLabels.paid} for a bigger allowance, or add your own Gemini key if your account offers that option.',
  ),
  FaqItem(
    'Plans',
    'What is the difference between ${PlanLabels.free} and ${PlanLabels.paid}?',
    '${PlanLabels.free} includes chatting with Shafeq, workout and nutrition plans, tracking and progress. ${PlanLabels.paid} adds meal photos in Add food and with Shafeq, and a bigger daily AI allowance. Plans and usage shows the full comparison.',
  ),
  FaqItem(
    'Plans',
    'How do I get ${PlanLabels.paid}?',
    'Open Plans and usage and tap the upgrade button. If your account uses manual approval, send a request there and our team will answer it.',
  ),
  FaqItem(
    'Plans',
    'How do I go back to ${PlanLabels.free}?',
    'Open Plans and usage and tap "Switch back to Free". You keep all your workouts and meals.',
  ),
  FaqItem(
    'Meals',
    'How do I estimate calories from a photo?',
    '${PlanLabels.paid} only. In Add food, or in Shafeq\'s chat, tap the photo icon, take a picture or choose one from your gallery, and check the result before adding it. Photos are sent to our server for analysis and are not saved in the app.',
  ),
  const FaqItem(
    'Meals',
    'How accurate are the estimates?',
    'They are estimates. Each result shows how confident the AI is. When it says low confidence, check the amounts yourself before adding the meal.',
  ),
  const FaqItem(
    'Using Forma',
    'Does Forma work offline?',
    'Workouts, meals and weight are saved on your phone and sent to the server when you are back online. Shafeq, meal estimates, support and updates need an internet connection.',
  ),
  const FaqItem(
    'Using Forma',
    'How do I update the app?',
    'On Android, open More, then Check for updates. If a newer version exists you can download it there. Some updates are required to keep syncing and cannot be skipped.',
  ),
  const FaqItem(
    'Privacy',
    'Is my data safe?',
    'The app talks only to the Forma server. AI provider keys never live in the app. If you add your own Gemini key it is stored encrypted on the server and never shown again.',
  ),
  const FaqItem(
    'Help',
    'How do I contact the team?',
    'Open More, then Contact support, and start a conversation. You will see the replies there.',
  ),
];
