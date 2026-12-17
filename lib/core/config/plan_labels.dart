/// How the paid plan is NAMED on screen. The server calls it `premium`
/// (`GET /api/subscription` -> plan: FREE | PRO | MAX); the product brief calls the
/// same tier "Pro". Change [paid] here and every new screen follows.
class PlanLabels {
  PlanLabels._();

  static const String free = 'Free';
  static const String paid = 'Premium';
}
