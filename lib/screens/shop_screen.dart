import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../models/auction.dart';
import '../models/reward.dart';
import '../services/auth_service_backend.dart';
import '../services/product_service_backend.dart';
import '../services/product_order_service_backend.dart';
import '../services/auction_service_backend.dart';
import '../services/reward_service_backend.dart';
import '../models/user.dart';
import '../providers/cart_provider.dart';
import 'product_details_screen.dart';
import 'bidding_details_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/app_image.dart';
import '../utils/currency_formatter.dart';
import '../utils/guest_action_guard.dart';
import '../utils/payment_input_formatters.dart';

/// ShopScreen - AnticoShop merchandise store
/// Users can browse products and manage a shopping cart
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _CheckoutContactInfo {
  final String name;
  final String username;
  final String address;
  final String country;
  final String city;
  final String phone;
  final String zipCode;

  const _CheckoutContactInfo({
    required this.name,
    required this.username,
    required this.address,
    required this.country,
    required this.city,
    required this.phone,
    required this.zipCode,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'username': username,
        'address': address,
        'country': country,
        'city': city,
        'phone': phone,
        'zip_code': zipCode,
      };
}

class _ShopScreenState extends State<ShopScreen> {
  List<Product> _products = [];
  List<Auction> _auctions = [];
  String _selectedCategory = 'All';
  final _authService = AuthServiceBackend();
  late User? _user;
  bool _isLoading = true;
  final List<String> _checkoutShippingMethods = const [
    'Standard (5-7 days)',
    'Express (2-3 days) +20.00',
  ];

  static const double _expressShippingFee = 20.0;

  double _shippingFeeFor(String shippingMethod) {
    return shippingMethod.startsWith('Express') ? _expressShippingFee : 0.0;
  }

  Future<_CheckoutContactInfo> _loadCheckoutContactInfo() async {
    final prefs = await SharedPreferences.getInstance();
    return _CheckoutContactInfo(
      name: prefs.getString('checkout_name') ?? '',
      username: prefs.getString('checkout_username') ?? _user?.username ?? '',
      address: prefs.getString('checkout_address') ?? '',
      country: prefs.getString('checkout_country') ?? '',
      city: prefs.getString('checkout_city') ?? '',
      phone: prefs.getString('checkout_phone') ?? _user?.phone ?? '',
      zipCode: prefs.getString('checkout_zip_code') ?? '',
    );
  }

  Future<void> _saveCheckoutContactInfo(_CheckoutContactInfo info) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('checkout_name', info.name);
    await prefs.setString('checkout_username', info.username);
    await prefs.setString('checkout_address', info.address);
    await prefs.setString('checkout_country', info.country);
    await prefs.setString('checkout_city', info.city);
    await prefs.setString('checkout_phone', info.phone);
    await prefs.setString('checkout_zip_code', info.zipCode);
  }

  void _showCheckoutSnackBar(SnackBar snackBar) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    });
  }

  @override
  void initState() {
    super.initState();
    _user = _authService.currentUser;
    _loadData();
  }

  /// Load products and auctions data
  Future<void> _loadData() async {
    try {
      final products = await ProductServiceBackend.getAllProducts();
      final auctions = await AuctionServiceBackend.getAllAuctions();
      await context.read<CartProvider>().loadCart();

      if (!mounted) return;

      setState(() {
        _products = products;
        _auctions = auctions;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading data: $e');
      if (!mounted) return;
      setState(() {
        _products = [];
        _auctions = [];
        _isLoading = false;
      });

      // Show error snackbar to user
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load data from server: $e'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () {
              setState(() => _isLoading = true);
              _loadData();
            },
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  /// Get unique categories
  List<String> get _categories {
    final categories = <String>{'All'};
    for (var product in _products) {
      categories.add(product.category);
    }
    return categories.toList();
  }

  /// Get filtered products
  List<Product> get _filteredProducts {
    final auctionProductIds = _auctions
        .map((auction) => auction.productId)
        .whereType<String>()
        .toSet();

    final visibleProducts = _products
        .where((product) => !auctionProductIds.contains(product.id))
        .toList();

    if (_selectedCategory == 'All') {
      return visibleProducts;
    }
    return visibleProducts
        .where((p) => p.category == _selectedCategory)
        .toList();
  }

  /// Add product to cart
  Future<void> _addToCart(Product product) async {
    if (_authService.isGuest) {
      GuestActionGuard.showRestriction(context, navigateToLogin: true);
      return;
    }

    try {
      await context.read<CartProvider>().addToCart(product);

      if (!mounted) return;
      setState(() {
        _products = _products.map((existing) {
          if (existing.id != product.id) {
            return existing;
          }
          final nextStock = existing.stock > 0 ? existing.stock - 1 : 0;
          return existing.copyWith(stock: nextStock);
        }).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} added to cart'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update cart: $e'),
          duration: const Duration(seconds: 3),
          backgroundColor: AppColors.error,
        ),
      );
      rethrow;
    }
  }

  /// Remove product from cart
  Future<void> _removeFromCart(int index) async {
    await context.read<CartProvider>().removeFromCart(index);
  }

  /// Update cart item quantity
  Future<void> _updateQuantity(int index, int newQuantity) async {
    await context.read<CartProvider>().updateQuantity(index, newQuantity);
  }

  bool get _hasActiveCoupon {
    if (_user == null || _user!.activeDiscountPercent <= 0) {
      return false;
    }

    return _user!.discountExpiresAt == null ||
        _user!.discountExpiresAt!.isAfter(DateTime.now());
  }

  String get _activeDiscountLabel {
    if (!_hasActiveCoupon) {
      return 'No active reward';
    }

    final percent = _user!.activeDiscountPercent.toStringAsFixed(0);
    if (_user!.discountExpiresAt == null) {
      return '$percent% reward ready';
    }

    final expiry = _user!.discountExpiresAt!;
    final day = expiry.day.toString().padLeft(2, '0');
    final month = expiry.month.toString().padLeft(2, '0');
    final hour = expiry.hour.toString().padLeft(2, '0');
    final minute = expiry.minute.toString().padLeft(2, '0');
    return '$percent% reward until $day/$month ${expiry.year} $hour:$minute';
  }

  bool get _showTopDiscountBanner => false;

  Future<void> _refreshUser() async {
    final refreshedUser = await _authService.refreshCurrentUser();
    if (!mounted) return;
    setState(() {
      _user = refreshedUser;
    });
  }

  Future<void> _showCheckoutSheet() async {
    final cartProvider = context.read<CartProvider>();
    if (cartProvider.cartItems.isEmpty) {
      return;
    }

    final savedInfo = await _loadCheckoutContactInfo();
    if (!mounted) return;

    final nameController = TextEditingController(text: savedInfo.name);
    final usernameController = TextEditingController(text: savedInfo.username);
    final addressController = TextEditingController(text: savedInfo.address);
    final countryController = TextEditingController(text: savedInfo.country);
    final cityController = TextEditingController(text: savedInfo.city);
    final phoneController = TextEditingController(text: savedInfo.phone);
    final zipController = TextEditingController(text: savedInfo.zipCode);
    final cardNumberController = TextEditingController();
    final cardExpiryController = TextEditingController();
    final cardCvcController = TextEditingController();

    String paymentMethod = 'card';
    String savingsMethod = _hasActiveCoupon ? 'reward' : 'none';
    String shippingMethod = _checkoutShippingMethods.first;
    Reward? selectedReward;
    bool isApplyingReward = false;
    bool isSubmitting = false;
    final rewardsFuture = _authService.getUserRewards();

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (context, setModalState) {
              final subtotal = cartProvider.cartSubtotal;
              final appliedPercent =
                  savingsMethod == 'reward' && _hasActiveCoupon
                      ? _user!.activeDiscountPercent
                      : 0.0;
              final discountAmount = subtotal * (appliedPercent / 100);
              final shippingFee = _shippingFeeFor(shippingMethod);
              final total = (subtotal - discountAmount + shippingFee)
                  .clamp(0.0, double.infinity);

              Future<void> applySelectedReward() async {
                if (selectedReward == null) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(
                      content: Text('Select a reward first'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }

                setModalState(() {
                  isApplyingReward = true;
                });

                try {
                  await RewardServiceBackend.applyUserReward(
                      selectedReward!.id);
                  await _refreshUser();
                  if (!mounted || !sheetContext.mounted) return;
                  setModalState(() {
                    savingsMethod = 'reward';
                    selectedReward = null;
                  });
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${_user?.activeDiscountPercent.toStringAsFixed(0) ?? '0'}% reward applied to your account',
                      ),
                      backgroundColor: AppColors.primaryOrange,
                    ),
                  );
                } catch (e) {
                  if (!sheetContext.mounted) return;
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: AppColors.error,
                    ),
                  );
                } finally {
                  if (sheetContext.mounted) {
                    setModalState(() {
                      isApplyingReward = false;
                    });
                  }
                }
              }

              Future<void> completeCheckout() async {
                final checkoutInfo = _CheckoutContactInfo(
                  name: nameController.text.trim(),
                  username: usernameController.text.trim(),
                  address: addressController.text.trim(),
                  country: countryController.text.trim(),
                  city: cityController.text.trim(),
                  phone: phoneController.text.trim(),
                  zipCode: zipController.text.trim(),
                );
                if ([
                  checkoutInfo.name,
                  checkoutInfo.username,
                  checkoutInfo.address,
                  checkoutInfo.country,
                  checkoutInfo.city,
                  checkoutInfo.phone,
                  checkoutInfo.zipCode,
                ].any((value) => value.isEmpty)) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Please complete your delivery information'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }
                if (!isValidCardNumber(cardNumberController.text) ||
                    !isValidExpiryDate(cardExpiryController.text) ||
                    !isValidCvc(cardCvcController.text)) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter valid card details'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }

                setModalState(() {
                  isSubmitting = true;
                });

                var resetSubmitting = true;
                try {
                  await _saveCheckoutContactInfo(checkoutInfo);
                  final orderItems = cartProvider.cartItems
                      .map(
                        (item) => {
                          'product_id': item.product.id,
                          'quantity': item.quantity,
                        },
                      )
                      .toList();

                  await ProductOrderServiceBackend.createOrder(
                    items: orderItems,
                    paymentMethod: 'card',
                    shippingMethod: shippingMethod,
                    shippingCountry: checkoutInfo.country,
                    discountPercent: appliedPercent,
                    shippingFee: shippingFee,
                    shippingInfo: checkoutInfo.toJson(),
                  );
                  await cartProvider.clearCart();
                  if (!mounted || !sheetContext.mounted) return;
                  resetSubmitting = false;
                  Navigator.of(sheetContext).pop();
                  _showCheckoutSnackBar(
                    const SnackBar(
                      content: Text('Card payment confirmed. Order placed.'),
                      backgroundColor: AppColors.primaryOrange,
                    ),
                  );
                } catch (e) {
                  if (!mounted || !sheetContext.mounted) return;
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    SnackBar(
                      content: Text('Checkout failed: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                } finally {
                  if (resetSubmitting && sheetContext.mounted) {
                    setModalState(() {
                      isSubmitting = false;
                    });
                  }
                }
              }

              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    20 + MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Checkout',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            IconButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Savings',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _CheckoutOptionTile(
                          title: 'No discount',
                          subtitle: 'Pay full price',
                          icon: Icons.remove_circle_outline,
                          groupValue: savingsMethod,
                          value: 'none',
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  setModalState(() {
                                    savingsMethod = value;
                                  });
                                },
                        ),
                        _CheckoutOptionTile(
                          title: 'Use Reward',
                          subtitle: _hasActiveCoupon
                              ? 'Use or replace your active reward discount'
                              : 'Activate one redeemed discount reward for this checkout',
                          icon: Icons.card_giftcard,
                          groupValue: savingsMethod,
                          value: 'reward',
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  setModalState(() {
                                    savingsMethod = value;
                                  });
                                },
                        ),
                        if (savingsMethod == 'reward') ...[
                          const SizedBox(height: 12),
                          if (_hasActiveCoupon) ...[
                            _CheckoutNotice(
                              icon: Icons.local_offer_outlined,
                              color: AppColors.primaryOrange,
                              message:
                                  'Active reward: $_activeDiscountLabel. This discount will be used at checkout.',
                            ),
                            const SizedBox(height: 12),
                          ],
                          FutureBuilder<List<Reward>>(
                            future: rewardsFuture,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return _CheckoutNotice(
                                  icon: Icons.error_outline,
                                  color: AppColors.error,
                                  message: 'Failed to load rewards',
                                );
                              }

                              final rewards = (snapshot.data ?? const [])
                                  .where((reward) =>
                                      reward.type == RewardType.discount &&
                                      reward.isValid)
                                  .toList();

                              if (rewards.isEmpty) {
                                if (_hasActiveCoupon) {
                                  return const SizedBox.shrink();
                                }
                                return const _CheckoutNotice(
                                  icon: Icons.info_outline,
                                  color: AppColors.textMuted,
                                  message:
                                      'No redeemed discount rewards available.',
                                );
                              }

                              if (selectedReward != null &&
                                  rewards.every((reward) =>
                                      reward.id != selectedReward!.id)) {
                                selectedReward = null;
                              }

                              return Column(
                                children: [
                                  ...rewards.map(
                                    (reward) => _RewardSelectionTile(
                                      reward: reward,
                                      selected: selectedReward?.id == reward.id,
                                      onTap: isSubmitting || isApplyingReward
                                          ? null
                                          : () {
                                              setModalState(() {
                                                selectedReward = reward;
                                              });
                                            },
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed:
                                          isApplyingReward || isSubmitting
                                              ? null
                                              : applySelectedReward,
                                      icon: isApplyingReward
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2),
                                            )
                                          : const Icon(Icons.flash_on_outlined),
                                      label:
                                          const Text('Apply Selected Reward'),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 18),
                        const Text(
                          'Delivery Information',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _CheckoutTextField(
                          controller: nameController,
                          label: 'Full name',
                          icon: Icons.person_outline,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: usernameController,
                          label: 'Username',
                          icon: Icons.alternate_email,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: addressController,
                          label: 'Address',
                          icon: Icons.home_outlined,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: countryController,
                          label: 'Country',
                          icon: Icons.public,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: cityController,
                          label: 'City',
                          icon: Icons.location_city_outlined,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: phoneController,
                          label: 'Phone number',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: zipController,
                          label: 'ZIP code',
                          icon: Icons.markunread_mailbox_outlined,
                          keyboardType: TextInputType.text,
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Shipping',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: shippingMethod,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.orange10,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: AppColors.orange20),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: AppColors.orange20),
                            ),
                          ),
                          items: _checkoutShippingMethods
                              .map(
                                (method) => DropdownMenuItem(
                                  value: method,
                                  child: Text(method),
                                ),
                              )
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  setModalState(() {
                                    shippingMethod = value;
                                  });
                                },
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Payment Method',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _CheckoutOptionTile(
                          title: 'Card',
                          subtitle: 'Pay with debit or credit card',
                          icon: Icons.credit_card,
                          groupValue: paymentMethod,
                          value: 'card',
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  setModalState(() {
                                    paymentMethod = value;
                                  });
                                },
                        ),
                        if (paymentMethod == 'card') ...[
                          const SizedBox(height: 4),
                          _InlineCardFields(
                            enabled: !isSubmitting,
                            cardNumberController: cardNumberController,
                            expiryController: cardExpiryController,
                            cvcController: cardCvcController,
                          ),
                        ],
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.orange10,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.orange20),
                          ),
                          child: Column(
                            children: [
                              _SummaryRow(
                                label: 'Subtotal',
                                value: CurrencyFormatter.formatEur2Decimals(
                                    subtotal),
                              ),
                              if (discountAmount > 0) ...[
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label:
                                      'Discount (${appliedPercent.toStringAsFixed(0)}%)',
                                  value:
                                      '-${CurrencyFormatter.formatEur2Decimals(discountAmount)}',
                                  valueColor: AppColors.primaryOrange,
                                ),
                              ],
                              if (shippingFee > 0) ...[
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label: 'Express shipping',
                                  value: CurrencyFormatter.formatEur2Decimals(
                                      shippingFee),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Divider(color: AppColors.orange20, height: 1),
                              const SizedBox(height: 10),
                              _SummaryRow(
                                label: 'Total',
                                value:
                                    CurrencyFormatter.formatEur2Decimals(total),
                                isStrong: true,
                                valueColor: AppColors.primaryOrange,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: isSubmitting ||
                                    (savingsMethod == 'reward' &&
                                        !_hasActiveCoupon)
                                ? null
                                : completeCheckout,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryOrange,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Text(
                                    'Pay Now',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
      usernameController.dispose();
      addressController.dispose();
      countryController.dispose();
      cityController.dispose();
      phoneController.dispose();
      zipController.dispose();
      cardNumberController.dispose();
      cardExpiryController.dispose();
      cardCvcController.dispose();
    }
  }

  Future<void> _showSingleProductCheckout(
    Product product, [
    BuildContext? checkoutContext,
  ]) async {
    final savedInfo = await _loadCheckoutContactInfo();
    if (!mounted) return;
    final modalContext = checkoutContext ?? context;
    if (!modalContext.mounted) return;

    final nameController = TextEditingController(text: savedInfo.name);
    final usernameController = TextEditingController(text: savedInfo.username);
    final addressController = TextEditingController(text: savedInfo.address);
    final countryController = TextEditingController(text: savedInfo.country);
    final cityController = TextEditingController(text: savedInfo.city);
    final phoneController = TextEditingController(text: savedInfo.phone);
    final zipController = TextEditingController(text: savedInfo.zipCode);
    final cardNumberController = TextEditingController();
    final cardExpiryController = TextEditingController();
    final cardCvcController = TextEditingController();

    String paymentMethod = 'card';
    String savingsMethod = _hasActiveCoupon ? 'reward' : 'none';
    String shippingMethod = _checkoutShippingMethods.first;
    Reward? selectedReward;
    bool isApplyingReward = false;
    bool isSubmitting = false;
    final rewardsFuture = _authService.getUserRewards();

    try {
      await showModalBottomSheet(
        context: modalContext,
        isScrollControlled: true,
        backgroundColor: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (context, setModalState) {
              final subtotal = product.price;
              final appliedPercent =
                  savingsMethod == 'reward' && _hasActiveCoupon
                      ? _user!.activeDiscountPercent
                      : 0.0;
              final discountAmount = subtotal * (appliedPercent / 100);
              final shippingFee = _shippingFeeFor(shippingMethod);
              final total = (subtotal - discountAmount + shippingFee)
                  .clamp(0.0, double.infinity);

              Future<void> applySelectedReward() async {
                if (selectedReward == null) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(
                      content: Text('Select a reward first'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }

                setModalState(() {
                  isApplyingReward = true;
                });

                try {
                  await RewardServiceBackend.applyUserReward(
                      selectedReward!.id);
                  await _refreshUser();
                  if (!mounted || !sheetContext.mounted) return;
                  setModalState(() {
                    savingsMethod = 'reward';
                    selectedReward = null;
                  });
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${_user?.activeDiscountPercent.toStringAsFixed(0) ?? '0'}% reward applied to your account',
                      ),
                      backgroundColor: AppColors.primaryOrange,
                    ),
                  );
                } catch (e) {
                  if (!sheetContext.mounted) return;
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: AppColors.error,
                    ),
                  );
                } finally {
                  if (sheetContext.mounted) {
                    setModalState(() {
                      isApplyingReward = false;
                    });
                  }
                }
              }

              Future<void> completeCheckout() async {
                final checkoutInfo = _CheckoutContactInfo(
                  name: nameController.text.trim(),
                  username: usernameController.text.trim(),
                  address: addressController.text.trim(),
                  country: countryController.text.trim(),
                  city: cityController.text.trim(),
                  phone: phoneController.text.trim(),
                  zipCode: zipController.text.trim(),
                );
                if ([
                  checkoutInfo.name,
                  checkoutInfo.username,
                  checkoutInfo.address,
                  checkoutInfo.country,
                  checkoutInfo.city,
                  checkoutInfo.phone,
                  checkoutInfo.zipCode,
                ].any((value) => value.isEmpty)) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Please complete your delivery information'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }
                if (!isValidCardNumber(cardNumberController.text) ||
                    !isValidExpiryDate(cardExpiryController.text) ||
                    !isValidCvc(cardCvcController.text)) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter valid card details'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }

                setModalState(() {
                  isSubmitting = true;
                });

                var resetSubmitting = true;
                try {
                  await _saveCheckoutContactInfo(checkoutInfo);
                  final orderItems = [
                    {
                      'product_id': product.id,
                      'quantity': 1,
                    }
                  ];

                  await ProductOrderServiceBackend.createOrder(
                    items: orderItems,
                    paymentMethod: 'card',
                    shippingMethod: shippingMethod,
                    shippingCountry: checkoutInfo.country,
                    discountPercent: appliedPercent,
                    shippingFee: shippingFee,
                    shippingInfo: checkoutInfo.toJson(),
                  );
                  if (!mounted || !sheetContext.mounted) return;
                  resetSubmitting = false;
                  Navigator.of(sheetContext).pop();
                  _showCheckoutSnackBar(
                    SnackBar(
                      content: Text(
                        'Card payment confirmed. ${product.name} ordered.',
                      ),
                      backgroundColor: AppColors.primaryOrange,
                    ),
                  );
                } catch (e) {
                  if (!mounted || !sheetContext.mounted) return;
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    SnackBar(
                      content: Text('Checkout failed: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                } finally {
                  if (resetSubmitting && sheetContext.mounted) {
                    setModalState(() {
                      isSubmitting = false;
                    });
                  }
                }
              }

              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    20 + MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Proceed to Checkout',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            IconButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.orange10,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.orange20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                product.category,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _SummaryRow(
                                label: 'Item price',
                                value: CurrencyFormatter.formatEur2Decimals(
                                    product.price),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Savings',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _CheckoutOptionTile(
                          title: 'No discount',
                          subtitle: 'Buy this item at the standard price',
                          icon: Icons.remove_circle_outline,
                          groupValue: savingsMethod,
                          value: 'none',
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  setModalState(() {
                                    savingsMethod = value;
                                  });
                                },
                        ),
                        _CheckoutOptionTile(
                          title: 'Use Reward',
                          subtitle: _hasActiveCoupon
                              ? 'Use or replace your active reward discount'
                              : 'Apply a redeemed discount reward before paying',
                          icon: Icons.card_giftcard,
                          groupValue: savingsMethod,
                          value: 'reward',
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  setModalState(() {
                                    savingsMethod = value;
                                  });
                                },
                        ),
                        if (savingsMethod == 'reward') ...[
                          const SizedBox(height: 12),
                          if (_hasActiveCoupon) ...[
                            _CheckoutNotice(
                              icon: Icons.local_offer_outlined,
                              color: AppColors.primaryOrange,
                              message:
                                  'Active reward: $_activeDiscountLabel. This discount will be used at checkout.',
                            ),
                            const SizedBox(height: 12),
                          ],
                          FutureBuilder<List<Reward>>(
                            future: rewardsFuture,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return const _CheckoutNotice(
                                  icon: Icons.error_outline,
                                  color: AppColors.error,
                                  message: 'Failed to load rewards',
                                );
                              }

                              final rewards = (snapshot.data ?? const [])
                                  .where((reward) =>
                                      reward.type == RewardType.discount &&
                                      reward.isValid)
                                  .toList();

                              if (rewards.isEmpty) {
                                if (_hasActiveCoupon) {
                                  return const SizedBox.shrink();
                                }
                                return const _CheckoutNotice(
                                  icon: Icons.info_outline,
                                  color: AppColors.textMuted,
                                  message:
                                      'No redeemed discount rewards available.',
                                );
                              }

                              if (selectedReward != null &&
                                  rewards.every((reward) =>
                                      reward.id != selectedReward!.id)) {
                                selectedReward = null;
                              }

                              return Column(
                                children: [
                                  ...rewards.map(
                                    (reward) => _RewardSelectionTile(
                                      reward: reward,
                                      selected: selectedReward?.id == reward.id,
                                      onTap: isSubmitting || isApplyingReward
                                          ? null
                                          : () {
                                              setModalState(() {
                                                selectedReward = reward;
                                              });
                                            },
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed:
                                          isApplyingReward || isSubmitting
                                              ? null
                                              : applySelectedReward,
                                      icon: isApplyingReward
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2),
                                            )
                                          : const Icon(Icons.flash_on_outlined),
                                      label:
                                          const Text('Apply Selected Reward'),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 18),
                        const Text(
                          'Delivery Information',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _CheckoutTextField(
                          controller: nameController,
                          label: 'Full name',
                          icon: Icons.person_outline,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: usernameController,
                          label: 'Username',
                          icon: Icons.alternate_email,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: addressController,
                          label: 'Address',
                          icon: Icons.home_outlined,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: countryController,
                          label: 'Country',
                          icon: Icons.public,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: cityController,
                          label: 'City',
                          icon: Icons.location_city_outlined,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: phoneController,
                          label: 'Phone number',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          enabled: !isSubmitting,
                        ),
                        _CheckoutTextField(
                          controller: zipController,
                          label: 'ZIP code',
                          icon: Icons.markunread_mailbox_outlined,
                          keyboardType: TextInputType.text,
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Shipping',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: shippingMethod,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.orange10,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: AppColors.orange20),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: AppColors.orange20),
                            ),
                          ),
                          items: _checkoutShippingMethods
                              .map(
                                (method) => DropdownMenuItem(
                                  value: method,
                                  child: Text(method),
                                ),
                              )
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  setModalState(() {
                                    shippingMethod = value;
                                  });
                                },
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Payment Method',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _CheckoutOptionTile(
                          title: 'Card',
                          subtitle: 'Pay with debit or credit card',
                          icon: Icons.credit_card,
                          groupValue: paymentMethod,
                          value: 'card',
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  setModalState(() {
                                    paymentMethod = value;
                                  });
                                },
                        ),
                        if (paymentMethod == 'card') ...[
                          const SizedBox(height: 4),
                          _InlineCardFields(
                            enabled: !isSubmitting,
                            cardNumberController: cardNumberController,
                            expiryController: cardExpiryController,
                            cvcController: cardCvcController,
                          ),
                        ],
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.orange10,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.orange20),
                          ),
                          child: Column(
                            children: [
                              _SummaryRow(
                                label: 'Subtotal',
                                value: CurrencyFormatter.formatEur2Decimals(
                                    subtotal),
                              ),
                              if (discountAmount > 0) ...[
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label:
                                      'Discount (${appliedPercent.toStringAsFixed(0)}%)',
                                  value:
                                      '-${CurrencyFormatter.formatEur2Decimals(discountAmount)}',
                                  valueColor: AppColors.primaryOrange,
                                ),
                              ],
                              if (shippingFee > 0) ...[
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label: 'Express shipping',
                                  value: CurrencyFormatter.formatEur2Decimals(
                                      shippingFee),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Divider(color: AppColors.orange20, height: 1),
                              const SizedBox(height: 10),
                              _SummaryRow(
                                label: 'Total',
                                value:
                                    CurrencyFormatter.formatEur2Decimals(total),
                                isStrong: true,
                                valueColor: AppColors.primaryOrange,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: isSubmitting ||
                                    (savingsMethod == 'reward' &&
                                        !_hasActiveCoupon)
                                ? null
                                : completeCheckout,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryOrange,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Text(
                                    'Pay Now',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
      usernameController.dispose();
      addressController.dispose();
      countryController.dispose();
      cityController.dispose();
      phoneController.dispose();
      zipController.dispose();
      cardNumberController.dispose();
      cardExpiryController.dispose();
      cardCvcController.dispose();
    }
  }

  /// Calculate cart total with active discount
  double get _cartTotal {
    final cartProvider = context.read<CartProvider>();
    double total = cartProvider.cartSubtotal;

    // Apply active discount if user has one
    if (_user != null && _user!.activeDiscountPercent > 0) {
      final isExpired = _user!.discountExpiresAt != null &&
          _user!.discountExpiresAt!.isBefore(DateTime.now());
      if (!isExpired) {
        final discountAmount = total * (_user!.activeDiscountPercent / 100);
        total -= discountAmount;
      }
    }

    return total;
  }

  /// Get discount amount for current cart
  double get _discountAmount {
    if (_user == null || _user!.activeDiscountPercent == 0) return 0.0;

    final isExpired = _user!.discountExpiresAt != null &&
        _user!.discountExpiresAt!.isBefore(DateTime.now());
    if (isExpired) return 0.0;

    final cartProvider = context.read<CartProvider>();
    double total = cartProvider.cartSubtotal;
    return total * (_user!.activeDiscountPercent / 100);
  }

  /// Get original cart total without discount
  double get _cartSubtotal {
    return context.read<CartProvider>().cartSubtotal;
  }

  /// Show cart bottom sheet
  void _showCart() {
    if (_authService.isGuest) {
      GuestActionGuard.showRestriction(context, navigateToLogin: true);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      builder: (context) => Consumer<CartProvider>(
        builder: (context, cartProvider, _) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Shopping Cart',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child:
                        const Icon(Icons.close, color: AppColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Cart items
              if (cartProvider.cartItems.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.shopping_cart_outlined,
                            size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 16),
                        Text(
                          'Your cart is empty',
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.3,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: List.generate(
                        cartProvider.cartItems.length,
                        (index) {
                          final cartItem = cartProvider.cartItems[index];
                          return Container(
                            key: ValueKey(cartItem.product.id),
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.orange10,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        cartItem.product.name,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _removeFromCart(index),
                                      icon: const Icon(Icons.close, size: 18),
                                      color: AppColors.error,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      CurrencyFormatter.formatEur2Decimals(
                                          cartItem.product.price),
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.orange10,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        children: [
                                          IconButton(
                                            onPressed: () => _updateQuantity(
                                              index,
                                              cartItem.quantity - 1,
                                            ),
                                            icon: const Icon(Icons.remove,
                                                size: 16),
                                            color: AppColors.textSecondary,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                            child: Text(
                                              '${cartItem.quantity}',
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () => _updateQuantity(
                                              index,
                                              cartItem.quantity + 1,
                                            ),
                                            icon:
                                                const Icon(Icons.add, size: 16),
                                            color: AppColors.textSecondary,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Total
              if (cartProvider.cartItems.isNotEmpty) ...[
                Divider(color: AppColors.orange20),
                const SizedBox(height: 12),

                // Subtotal and discount row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Subtotal:',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '\$${_cartSubtotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),

                // Discount row (if applicable)
                if (_discountAmount > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Discount (',
                            style: TextStyle(
                              color: AppColors.primaryOrange,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${_user?.activeDiscountPercent.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              color: AppColors.primaryOrange,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            '):',
                            style: TextStyle(
                              color: AppColors.primaryOrange,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '-\$${_discountAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppColors.primaryOrange,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 12),
                Divider(color: AppColors.orange20),
                const SizedBox(height: 12),

                // Final Total
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total:',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '\$${_cartTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _authService.isGuest
                        ? null
                        : () async {
                            Navigator.pop(context);
                            await _showCheckoutSheet();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Proceed to Checkout',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() => _isLoading = true);
          _loadData();
        },
        tooltip: 'Load Live Auctions',
        child: const Icon(Icons.refresh),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AnticoShop',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            'Official merchandise & exclusive items',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                          ),
                        ],
                      ),
                      // Cart button
                      GestureDetector(
                        onTap: _showCart,
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.orange10,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.orange20),
                              ),
                              child: const Icon(
                                Icons.shopping_bag,
                                color: AppColors.textPrimary,
                                size: 24,
                              ),
                            ),
                            Consumer<CartProvider>(
                              builder: (context, cartProvider, _) {
                                if (cartProvider.cartItems.isNotEmpty) {
                                  return Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AppColors.error,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${cartProvider.cartItems.length}',
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Active discount banner
                  if (_showTopDiscountBanner)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primaryOrange,
                            AppColors.primaryOrange
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: AppColors.textPrimary, width: 2),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.local_offer,
                              color: AppColors.textPrimary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            '🎉 ${_user!.activeDiscountPercent.toStringAsFixed(0)}% DISCOUNT ACTIVE on all items!',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Category filter
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories
                          .map(
                            (category) => Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = category;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _selectedCategory == category
                                        ? AppColors.primaryOrange
                                        : AppColors.orange10,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _selectedCategory == category
                                          ? AppColors.primaryOrange
                                          : AppColors.orange20,
                                    ),
                                  ),
                                  child: Text(
                                    category,
                                    style: TextStyle(
                                      color: _selectedCategory == category
                                          ? AppColors.textPrimary
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // This Week Exclusive Items - Auctions
                  Text(
                    'This Week Exclusive Items',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 280,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _auctions
                            .map((auction) => Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: _buildAuctionCard(auction),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Regular products section
                  Text(
                    'Shop All Products',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 270,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return _buildProductCard(product);
                    },
                  ),
                ],
              ),
            ),
    );
  }

  /// Build auction card widget
  Widget _buildAuctionCard(Auction auction) {
    return GestureDetector(
      onTap: () {
        if (_authService.isGuest) {
          GuestActionGuard.showRestriction(context, navigateToLogin: true);
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BiddingDetailsScreen(auction: auction),
          ),
        );
      },
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.textPrimary, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Stack(
                children: [
                  if (auction.imageUrl != null)
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: AppImage(
                        imageUrl: auction.imageUrl,
                        fit: BoxFit.cover,
                        fallback: const AppImagePlaceholder(
                          icon: Icons.gavel,
                          iconSize: 40,
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primaryOrange,
                            AppColors.primaryOrange
                          ],
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.gavel,
                          size: 40,
                          color: AppColors.orange20,
                        ),
                      ),
                    ),
                  // Rare badge
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '✨ RARE',
                        style: TextStyle(
                          color: AppColors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Auction info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    Text(
                      auction.productName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const Spacer(),

                    // Current bid
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Bid',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 9,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatEurNoDecimals(
                              auction.highestBid),
                          style: const TextStyle(
                            color: AppColors.primaryOrange,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Time remaining
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: auction.isActive
                            ? AppColors.error
                            : AppColors.orange20,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        auction.isActive ? auction.timeRemaining : 'Closed',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Bid Now button
                    SizedBox(
                      width: double.infinity,
                      height: 32,
                      child: ElevatedButton(
                        onPressed: auction.isActive
                            ? () {
                                if (_authService.isGuest) {
                                  GuestActionGuard.showRestriction(
                                    context,
                                    navigateToLogin: true,
                                  );
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        BiddingDetailsScreen(auction: auction),
                                  ),
                                );
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          disabledBackgroundColor: AppColors.textMuted,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: const Text(
                          'BID NOW',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build product card widget
  Widget _buildProductCard(Product product) {
    final placeholder = const AppImagePlaceholder(
      icon: Icons.shopping_bag,
      iconSize: 40,
    );

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(
              product: product,
              isGuest: _authService.isGuest,
              onAddToCart: () => _addToCart(product),
              onBuyNow: (detailsContext) =>
                  _showSingleProductCheckout(product, detailsContext),
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image placeholder
            Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: product.imageUrl != null
                  ? ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: AppImage(
                        imageUrl: product.imageUrl,
                        fit: BoxFit.cover,
                        fallback: placeholder,
                      ),
                    )
                  : placeholder,
            ),

            // Product info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    Text(
                      product.name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Category
                    Text(
                      product.category,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const Spacer(),

                    // Price and rating
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          CurrencyFormatter.formatEur2Decimals(product.price),
                          style: const TextStyle(
                            color: AppColors.primaryOrange,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(Icons.star,
                                size: 12, color: AppColors.primaryOrange),
                            Text(
                              '${product.rating}',
                              style: const TextStyle(
                                color: AppColors.primaryOrange,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // View product button
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProductDetailsScreen(
                                product: product,
                                isGuest: _authService.isGuest,
                                onAddToCart: () => _addToCart(product),
                                onBuyNow: (detailsContext) =>
                                    _showSingleProductCheckout(
                                        product, detailsContext),
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          disabledBackgroundColor: AppColors.textMuted,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: const Text(
                          'View Product',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckoutOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String groupValue;
  final String value;
  final ValueChanged<String>? onChanged;

  const _CheckoutOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.groupValue,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = groupValue == value;
    final enabled = onChanged != null;
    final color = enabled ? AppColors.textPrimary : AppColors.textMuted;

    return GestureDetector(
      onTap: enabled && onChanged != null ? () => onChanged!(value) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.orange10 : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryOrange : AppColors.orange20,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? AppColors.primaryOrange : color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: enabled
                          ? AppColors.textSecondary
                          : AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Radio<String>(
              value: value,
              groupValue: groupValue,
              onChanged: enabled && onChanged != null
                  ? (newValue) {
                      if (newValue != null) {
                        onChanged!(newValue);
                      }
                    }
                  : null,
              activeColor: AppColors.primaryOrange,
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckoutTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;
  final bool enabled;

  const _CheckoutTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: AppColors.orange10,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.orange20),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.orange20),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primaryOrange),
          ),
        ),
      ),
    );
  }
}

class _InlineCardFields extends StatelessWidget {
  final bool enabled;
  final TextEditingController cardNumberController;
  final TextEditingController expiryController;
  final TextEditingController cvcController;

  const _InlineCardFields({
    required this.enabled,
    required this.cardNumberController,
    required this.expiryController,
    required this.cvcController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orange10,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              _PaymentBadge(label: 'Visa'),
              SizedBox(width: 6),
              _PaymentBadge(label: 'Mastercard'),
              SizedBox(width: 6),
              _PaymentBadge(label: 'Stripe'),
            ],
          ),
          const SizedBox(height: 12),
          _CardDetailField(
            controller: cardNumberController,
            enabled: enabled,
            label: 'Card number',
            hint: '4242 4242 4242 4242',
            icon: Icons.credit_card,
            keyboardType: TextInputType.number,
            inputFormatters: const [CardNumberInputFormatter()],
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _CardDetailField(
                  controller: expiryController,
                  enabled: enabled,
                  label: 'MM/YY',
                  hint: '03/29',
                  icon: Icons.calendar_today_outlined,
                  keyboardType: TextInputType.datetime,
                  inputFormatters: const [ExpiryDateInputFormatter()],
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CardDetailField(
                  controller: cvcController,
                  enabled: enabled,
                  label: 'CVC',
                  hint: '123',
                  icon: Icons.lock_outline,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [FixedLengthDigitsInputFormatter(4)],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardDetailField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final TextInputAction? textInputAction;

  const _CardDetailField({
    required this.controller,
    required this.enabled,
    required this.label,
    required this.hint,
    required this.icon,
    required this.keyboardType,
    required this.inputFormatters,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.orange20),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.orange20),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryOrange),
        ),
      ),
    );
  }
}

class _PaymentBadge extends StatelessWidget {
  final String label;

  const _PaymentBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RewardSelectionTile extends StatelessWidget {
  final Reward reward;
  final bool selected;
  final VoidCallback? onTap;

  const _RewardSelectionTile({
    required this.reward,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final percent = reward.value.toStringAsFixed(0);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.orange10 : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryOrange : AppColors.orange20,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.percent,
              color:
                  selected ? AppColors.primaryOrange : AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reward.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reward.description.isEmpty
                        ? '$percent% discount reward'
                        : reward.description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$percent%',
              style: const TextStyle(
                color: AppColors.primaryOrange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckoutNotice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;

  const _CheckoutNotice({
    required this.icon,
    required this.color,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isStrong;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isStrong = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: isStrong ? AppColors.textPrimary : AppColors.textSecondary,
      fontWeight: isStrong ? FontWeight.w700 : FontWeight.w500,
      fontSize: isStrong ? 16 : 14,
    );

    final valueStyle = TextStyle(
      color: valueColor ??
          (isStrong ? AppColors.textPrimary : AppColors.textSecondary),
      fontWeight: isStrong ? FontWeight.w700 : FontWeight.w600,
      fontSize: isStrong ? 16 : 14,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: labelStyle),
        Text(value, style: valueStyle),
      ],
    );
  }
}
