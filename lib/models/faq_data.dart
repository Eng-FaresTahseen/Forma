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
    'Shafeq messages and meal-photo analyses have separate daily allowances. Open Plans and usage to see each allowance and when it resets. When one is used up, that feature pauses until its reset.',
  ),
  const FaqItem(
    'Shafeq',
    'I reached my daily limit. What can I do?',
    'Wait for the reset time shown in Shafeq\'s chat, or upgrade to ${PlanLabels.paid} for a bigger allowance.',
  ),
  FaqItem(
    'Plans',
    'What is the difference between ${PlanLabels.free} and ${PlanLabels.paid}?',
    '${PlanLabels.free} includes core Shafeq chat, limited workout and nutrition plan widgets, tracking and progress. ${PlanLabels.paid} costs 199 EGP per month and adds a larger daily AI allowance, full workout and nutrition plan widgets, meal-photo analysis and a higher monthly AI allowance. Plans and usage shows the comparison and the current allowance.',
  ),
  FaqItem(
    'Plans',
    'How do I get ${PlanLabels.paid}?',
    'Pro costs 199 EGP per month. Open Plans and usage to request activation or redeem a code; the Forma team handles activation.',
  ),
  FaqItem(
    'Plans',
    'How do I go back to ${PlanLabels.free}?',
    'Contact Forma support to request a switch back to Free. Your saved workouts, meals and progress remain in your account.',
  ),
  FaqItem(
    'Meals',
    'How do I estimate calories from a photo?',
    'This is a ${PlanLabels.paid} feature. In Add food, or in Shafeq\'s chat, tap the photo icon, take a picture or choose one from your gallery, and check the result before adding it. Photos are sent to our server for analysis and are not saved in the app.',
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
    'The app talks only to the Forma server. AI provider keys never live in the app.',
  ),
  const FaqItem(
    'Help',
    'How do I contact the team?',
    'Open More, then Contact support, and start a conversation. You will see the replies there.',
  ),
];
