import '../../menu/domain/menu_entities.dart';
import 'cart_cubit.dart';

/// Passed as GoRouter `extra` to the checkout page.
class CheckoutArgs {
  const CheckoutArgs({required this.cart, this.offers = const []});
  final CartCubit cart;

  /// Offers running now (from the POS menu already loaded).
  final List<Offer> offers;
}
