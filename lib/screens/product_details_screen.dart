import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/product.dart';
import '../services/review_service_backend.dart';
import '../services/auth_service_backend.dart';
import '../theme/app_colors.dart';
import '../widgets/app_image.dart';
import '../utils/currency_formatter.dart';
import '../utils/guest_action_guard.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  final Future<void> Function() onAddToCart;
  final Future<void> Function(String shippingMethod, String shippingCountry)
      onBuyNow;
  final bool isGuest;

  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.onAddToCart,
    required this.onBuyNow,
    this.isGuest = false,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  String? _selectedSize;
  String? _selectedShippingMethod;
  String? _selectedLocation;
  late List<Review> _reviews;
  bool _isLoadingReviews = true;
  bool _isLoadingReviewEligibility = true;
  ReviewEligibility? _reviewEligibility;
  late int _availableStock;

  final List<String> _sizes = ['S', 'M', 'L', 'XL', 'XXL'];
  final List<String> _shippingMethods = [
    'Standard (5-7 days)',
    'Express (2-3 days)',
  ];
  final List<String> _locations = [
    'Albania',
    'Algeria',
    'Argentina',
    'Australia',
    'Austria',
    'Bangladesh',
    'Belgium',
    'Brazil',
    'Canada',
    'Chile',
    'China',
    'Colombia',
    'Croatia',
    'Cyprus',
    'Czech Republic',
    'Denmark',
    'Egypt',
    'Estonia',
    'Finland',
    'France',
    'Germany',
    'Greece',
    'Hong Kong',
    'Hungary',
    'India',
    'Indonesia',
    'Ireland',
    'Israel',
    'Italy',
    'Japan',
    'Kenya',
    'South Korea',
    'Latvia',
    'Lithuania',
    'Luxembourg',
    'Malaysia',
    'Mexico',
    'Netherlands',
    'New Zealand',
    'Nigeria',
    'Norway',
    'Pakistan',
    'Peru',
    'Philippines',
    'Poland',
    'Portugal',
    'Romania',
    'Russia',
    'Saudi Arabia',
    'Singapore',
    'Slovakia',
    'Slovenia',
    'Spain',
    'Sweden',
    'Switzerland',
    'Thailand',
    'Turkey',
    'Ukraine',
    'United Arab Emirates',
    'United Kingdom',
    'United States',
    'Vietnam',
    'South Africa',
  ];

  @override
  void initState() {
    super.initState();
    _reviews = List.from(widget.product.reviews);
    _availableStock = widget.product.stock;
    _loadReviews();
    _loadReviewEligibility();
  }

  bool get _isWearable =>
      widget.product.category.toLowerCase().contains('apparel') ||
      widget.product.category.toLowerCase().contains('clothing') ||
      widget.product.category.toLowerCase().contains('wearable');

  bool _validatePurchaseOptions() {
    if (_isWearable && _selectedSize == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a size'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
      return false;
    }

    if (_selectedShippingMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a shipping method'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
      return false;
    }

    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a country'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
      return false;
    }

    return true;
  }

  /// Load reviews from backend
  Future<void> _loadReviews() async {
    try {
      final reviewsData = await ReviewServiceBackend.getReviewsByItem(
        type: 'product',
        itemId: widget.product.id,
      );

      if (mounted) {
        setState(() {
          // Convert dynamic data to Review objects
          _reviews = reviewsData.map((review) {
            if (review is Review) {
              return review;
            }
            // Handle case where backend returns raw data
            final isAnonymous =
                review['is_anonymous'] == true || review['is_anonymous'] == 1;
            return Review(
              id: review['id']?.toString() ?? DateTime.now().toString(),
              authorName: isAnonymous
                  ? 'Anonymous'
                  : (review['username'] ??
                      review['author_name'] ??
                      review['authorName'] ??
                      'Anonymous'),
              rating: review['rating'] is num
                  ? (review['rating'] as num).toInt()
                  : int.tryParse(review['rating']?.toString() ?? '') ?? 5,
              text: review['comment'] ?? review['text'] ?? '',
              createdAt: review['created_at'] != null
                  ? DateTime.parse(review['created_at'])
                  : review['createdAt'] is DateTime
                      ? review['createdAt']
                      : DateTime.now(),
              isAnonymous: isAnonymous,
            );
          }).toList();
          _isLoadingReviews = false;
        });
      }
    } catch (e) {
      print('Error loading reviews: $e');
      // Fall back to local reviews if backend fetch fails
      if (mounted) {
        setState(() {
          _isLoadingReviews = false;
        });
      }
    }
  }

  Future<void> _loadReviewEligibility() async {
    if (widget.isGuest) {
      setState(() {
        _isLoadingReviewEligibility = false;
        _reviewEligibility = const ReviewEligibility(
          eligible: false,
          requiresVerification: true,
          message:
              'Log in, then use the verification code from My Orders to review this product.',
          verificationLocation: 'My Orders',
        );
      });
      return;
    }

    try {
      final eligibility = await ReviewServiceBackend.getReviewEligibility(
        type: 'product',
        itemId: widget.product.id,
      );

      if (mounted) {
        setState(() {
          _reviewEligibility = eligibility;
          _isLoadingReviewEligibility = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingReviewEligibility = false;
          _reviewEligibility = const ReviewEligibility(
            eligible: false,
            requiresVerification: true,
            message:
                'We could not verify review access right now. Try again in a moment.',
            verificationLocation: 'My Orders',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          widget.product.name,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image / placeholder
            GestureDetector(
              onTap: () {
                if (widget.product.imageUrl != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _FullScreenImage(
                        imageUrl: widget.product.imageUrl!,
                        title: widget.product.name,
                      ),
                    ),
                  );
                }
              },
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [AppColors.primaryOrange, AppColors.primaryOrange],
                  ),
                ),
                child: widget.product.imageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppImage(
                          imageUrl: widget.product.imageUrl,
                          fit: BoxFit.cover,
                          fallback: const AppImagePlaceholder(
                              icon: Icons.shopping_bag),
                        ),
                      )
                    : const Center(
                        child: Icon(
                          Icons.shopping_bag,
                          size: 56,
                          color: AppColors.orange20,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Category + price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.product.category,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatEur2Decimals(
                          widget.product.price),
                      style: const TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  _availableStock > 0 ? 'In stock' : 'Out of stock',
                  style: TextStyle(
                    color: _availableStock > 0
                        ? AppColors.primaryOrange
                        : AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Description
            Text(
              'Description',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.product.description,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),

            // Size selection for wearables
            if (_isWearable) ...[
              Text(
                'Size',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                children: _sizes.map((size) {
                  final isSelected = _selectedSize == size;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedSize = size;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryOrange
                            : AppColors.orange20,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              isSelected ? AppColors.white : AppColors.orange20,
                        ),
                      ),
                      child: Text(
                        size,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            // Shipping method
            Text(
              'Shipping Method',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.orange10,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.orange20),
              ),
              child: Column(
                children: _shippingMethods.map((method) {
                  final isSelected = _selectedShippingMethod == method;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedShippingMethod = method;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryOrange
                            : Colors.transparent,
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.orange20,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.white
                                    : AppColors.textSecondary,
                                width: 2,
                              ),
                            ),
                            child: isSelected
                                ? Center(
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.primaryOrange,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              method,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Delivery location
            Text(
              'Select Country',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.orange20),
              ),
              child: DropdownButton<String>(
                value: _selectedLocation,
                hint: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'Choose a country',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                dropdownColor: AppColors.white,
                isExpanded: true,
                underline: const SizedBox(),
                items: _locations.map((String location) {
                  return DropdownMenuItem<String>(
                    value: location,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        location,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedLocation = newValue;
                    });
                  }
                },
              ),
            ),
            const SizedBox(height: 24),

            // Reviews section
            Text(
              'Reviews',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            // Write review button
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: _isLoadingReviewEligibility
                    ? null
                    : () {
                        if (widget.isGuest) {
                          GuestActionGuard.showRestriction(
                            context,
                            navigateToLogin: true,
                          );
                          return;
                        }
                        if (!(_reviewEligibility?.eligible ?? false)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _reviewEligibility?.message ??
                                    'Only verified buyers can review this product.',
                              ),
                              backgroundColor: AppColors.error,
                            ),
                          );
                          return;
                        }
                        _showReviewDialog();
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange20,
                  disabledBackgroundColor: AppColors.orange10,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Write a Review',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isLoadingReviewEligibility
                  ? 'Checking review verification...'
                  : (_reviewEligibility?.message ??
                      'Use the review code from My Orders to post a review.'),
              style: TextStyle(
                color: (_reviewEligibility?.eligible ?? false)
                    ? AppColors.textSecondary
                    : AppColors.error,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),

            // Display reviews
            if (_isLoadingReviews)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primaryOrange),
                  ),
                ),
              )
            else if (_reviews.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    'No reviews yet. Be the first to review!',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              Container(
                constraints: const BoxConstraints(maxHeight: 400),
                decoration: BoxDecoration(
                  color: AppColors.orange10,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.orange20),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _reviews.length,
                  itemBuilder: (context, index) {
                    final review = _reviews[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.orange20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  review.isAnonymous
                                      ? 'Anonymous'
                                      : review.authorName,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Row(
                                children: List.generate(5, (i) {
                                  return Icon(
                                    Icons.star,
                                    size: 14,
                                    color: i < review.rating
                                        ? AppColors.primaryOrange
                                        : AppColors.textMuted,
                                  );
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            review.text,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatDate(review.createdAt),
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 24),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _availableStock > 0
                          ? () async {
                              if (widget.isGuest) {
                                GuestActionGuard.showRestriction(
                                  context,
                                  navigateToLogin: true,
                                );
                                return;
                              }
                              if (!_validatePurchaseOptions()) return;

                              try {
                                await widget.onAddToCart();
                              } catch (_) {
                                return;
                              }
                              if (!mounted) return;
                              setState(() {
                                _availableStock = _availableStock > 0
                                    ? _availableStock - 1
                                    : 0;
                              });
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orange20,
                        disabledBackgroundColor: AppColors.orange10,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Add to Cart',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _availableStock > 0
                          ? () async {
                              if (widget.isGuest) {
                                GuestActionGuard.showRestriction(
                                  context,
                                  navigateToLogin: true,
                                );
                                return;
                              }
                              if (!_validatePurchaseOptions()) return;
                              await widget.onBuyNow(
                                _selectedShippingMethod!,
                                _selectedLocation!,
                              );
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        disabledBackgroundColor: AppColors.orange10,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Buy Now',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// Format date for display
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }

  /// Show review dialog
  void _showReviewDialog() {
    // Check if user is a guest
    final authService = AuthServiceBackend();
    if (authService.isGuest || widget.isGuest) {
      GuestActionGuard.showRestriction(context, navigateToLogin: true);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => _ReviewDialogWidget(
        productId: widget.product.id,
        verificationLocation:
            _reviewEligibility?.verificationLocation ?? 'My Orders',
        onReviewPosted: _loadReviews,
      ),
    );
  }
}

/// Review Dialog Widget - Dedicated StatefulWidget for review dialog
class _ReviewDialogWidget extends StatefulWidget {
  final String productId;
  final String verificationLocation;
  final VoidCallback onReviewPosted;

  const _ReviewDialogWidget({
    required this.productId,
    required this.verificationLocation,
    required this.onReviewPosted,
  });

  @override
  State<_ReviewDialogWidget> createState() => _ReviewDialogWidgetState();
}

class _ReviewDialogWidgetState extends State<_ReviewDialogWidget> {
  int _rating = 5;
  bool _isAnonymous = false;
  late TextEditingController _reviewController;
  late TextEditingController _verificationController;

  @override
  void initState() {
    super.initState();
    _reviewController = TextEditingController();
    _verificationController = TextEditingController();
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _verificationController.dispose();
    super.dispose();
  }

  Future<void> _pasteVerificationCode() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clipboard is empty'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _verificationController.text = text;
      _verificationController.selection = TextSelection.collapsed(
        offset: _verificationController.text.length,
      );
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Review code pasted'),
        backgroundColor: AppColors.primaryOrange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      title: const Text(
        'Write a Review',
        style: TextStyle(color: AppColors.textPrimary),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Rating selector
            const Text(
              'Rating',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _rating = index + 1;
                    });
                  },
                  child: Icon(
                    Icons.star,
                    size: 32,
                    color: index < _rating
                        ? AppColors.primaryOrange
                        : AppColors.textMuted,
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),

            // Review text
            const Text(
              'Your Review',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reviewController,
              maxLines: 4,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Share your thoughts...',
                hintStyle: TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Verification Code',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the code from ${widget.verificationLocation}.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _pasteVerificationCode,
                icon: const Icon(Icons.content_paste, size: 18),
                label: const Text('Paste'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryOrange,
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                ),
              ),
            ),
            TextField(
              controller: _verificationController,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'PRD-0001-AB12CD34',
                hintStyle: TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Anonymous checkbox
            Row(
              children: [
                Checkbox(
                  value: _isAnonymous,
                  onChanged: (value) {
                    setState(() {
                      _isAnonymous = value ?? false;
                      print(
                          'DEBUG: Checkbox tapped, _isAnonymous now: $_isAnonymous');
                    });
                  },
                  fillColor: MaterialStateProperty.all(AppColors.primaryOrange),
                  checkColor: AppColors.white,
                ),
                const Text(
                  'Post as Anonymous',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_reviewController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please write a review'),
                  backgroundColor: AppColors.primaryOrange,
                ),
              );
              return;
            }

            if (_verificationController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enter your verification code'),
                  backgroundColor: AppColors.primaryOrange,
                ),
              );
              return;
            }

            try {
              // Debug: print the anonymous flag value
              print(
                  'DEBUG: _isAnonymous value before creating review: $_isAnonymous');
              print('DEBUG: _rating value: $_rating');
              print('DEBUG: comment: ${_reviewController.text}');

              // Save review to backend
              final success = await ReviewServiceBackend.createReview(
                productId: widget.productId,
                rating: _rating,
                comment: _reviewController.text,
                isAnonymous: _isAnonymous,
                verificationCode: _verificationController.text,
              );

              if (success && mounted) {
                // Close the dialog first
                Navigator.pop(context);

                // Refresh reviews from backend to persist across navigation
                widget.onReviewPosted();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Review posted successfully!'),
                    backgroundColor: AppColors.primaryOrange,
                  ),
                );
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to post review'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                print('Review creation error: $e'); // Debug log
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Error: ${e.toString().replaceAll('Exception:', '').trim()}'),
                    backgroundColor: AppColors.error,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
          ),
          child: const Text(
            'Post Review',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

/// Full screen image viewer
class _FullScreenImage extends StatelessWidget {
  final String imageUrl;
  final String title;

  const _FullScreenImage({
    required this.imageUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          title,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
      ),
      body: Center(
        child: AppImage(
          imageUrl: imageUrl,
          fit: BoxFit.contain,
          fallback: const AppImagePlaceholder(icon: Icons.shopping_bag),
        ),
      ),
    );
  }
}
