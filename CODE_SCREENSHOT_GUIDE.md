# Code Screenshot Guide for Thesis

Use this file as a checklist. For every UI screenshot in `assets/images/Word doc`, open the matching Dart file and take a screenshot of only the suggested short line range. The screenshot should show the most important code idea; the full function can be explained later in the thesis text.

| Thesis screenshot | Code to screenshot | Why this code fits |
|---|---|---|
| `guest landing page.png` | `lib/screens/login_screen.dart`, lines 143-165 | Guest login action. |
| `loginpage.png` | `lib/screens/login_screen.dart`, lines 46-80 | Login validation and backend call. |
| `singup.png` | `lib/screens/register_screen.dart`, lines 49-85 | Registration validation and submit start. |

| `loginlandingafterspin.png` | `lib/screens/wheel_screen.dart`, lines 368-430 | Reward result dialog start. |
| `loginuserlandingpagewheelreward.png` | `lib/screens/home_screen.dart`, lines 154-174 | Home screen opens the wheel popup. |

| `wheel page.png` | `lib/screens/wheel_screen.dart`, lines 167-230 | Wheel spin backend call and selected reward logic. |
| `guesttryagain.png` | `lib/screens/wheel_screen.dart`, lines 190-210 | Guest wheel fallback to try-again reward. |

| `coins page.png` | `lib/providers/coin_provider.dart`, lines 1-30 | Coin state and add/redeem methods. |
| `anticoshop.png` | `lib/screens/shop_screen.dart`, lines 1733-1765 | Product grid rendering. |
| `product details.png` | `lib/screens/product_details_screen.dart`, lines 255-310 | Product detail screen layout start. |
| `product checkout page with discount.png` | `lib/screens/shop_screen.dart`, lines 249-315 | Applying reward discount during checkout. |

| `how my order works.png` | `lib/screens/profile_screen.dart`, lines 231-285 | Confirming order receipt and opening issue dialog. |
| `open ticket for products if any issue.png` | `lib/screens/profile_screen.dart`, lines 264-310 | Opening product issue ticket dialog. |
| `msg notifiaction for user.png` | `lib/screens/messages_screen.dart`, lines 104-165 | Loading and listing user notifications. |

| `profile with orders .png` | `lib/screens/profile_screen.dart`, lines 1245-1295 | Orders list builder. |
| `user blank profile.png` | `lib/screens/profile_screen.dart`, lines 416-455 | Loading user profile data. |
| `user profile filled.png` | `lib/screens/profile_screen.dart`, lines 556-610 | Profile screen header and user display. |
| `guestprofile.png` | `lib/screens/profile_screen.dart`, lines 640-670 | Guest profile sign-in navigation. |
| `event page.png` | `lib/screens/home_screen.dart`, lines 85-115 | Loading events from backend. |

| `festival detail page.png` | `lib/screens/event_details_screen.dart`, lines 1053-1115 | Event detail UI start. |
| `event checkout.png` | `lib/screens/event_details_screen.dart`, lines 1312-1365 | Festival checkout completion block. |


| `cinema seat seletion.png` | `lib/screens/cinema_seat_selection_screen.dart`, lines 52-82 | Cinema seat tap/select logic. |
| `stadium seat picking.png` | `lib/screens/stadium_seat_selection_screen.dart`, lines 176-215 | Stadium seat tap/select logic. |

| `guest limitation.png` | `lib/utils/guest_action_guard.dart`, lines 5-35 | Shared guest restriction popup. |
| `guest limitation bidding.png` | `lib/screens/bidding_details_screen.dart`, lines 213-225 | Guest check before bid placement. |
| `guest limitation bookign seats.png` | `lib/screens/cinema_seat_selection_screen.dart`, lines 565-600 | Booking flow start and guest restriction area. |

| `bidding products.png` | `lib/screens/bidding_details_screen.dart`, lines 213-260 | Bid validation and backend submit. |
| `how reviews work.png` | `lib/screens/product_details_screen.dart`, lines 160-215 | Loading reviews and review eligibility. |

| `admin dashboard.png` | `lib/screens/admin/admin_home_screen.dart`, lines 43-105 | Admin dashboard navigation tiles. |
| `manageevents.png` | `lib/screens/admin/admin_events_screen_view.dart`, lines 54-95 | Edit/delete event actions. |
| `createevent.png` | `lib/screens/admin/admin_event_form_screen.dart`, lines 123-170 | Event form submit start. |

| `manageproducts.png` | `lib/screens/admin/admin_products_screen.dart`, lines 32-75 | Product edit/delete actions. |
| `create product.png` | `lib/screens/admin/admin_product_form_screen.dart`, lines 62-105 | Product form submit logic. |

| `manage reservations.png` | `lib/screens/admin/admin_reservations_screen.dart`, lines 39-85 | Reservation status update dialog. |
| `manage reviews.png` | `lib/screens/admin/admin_reviews_screen.dart`, lines 55-105 | Review visibility/delete actions. |
| `manage rewards.png` | `lib/screens/admin/admin_rewards_screen.dart`, lines 31-75 | Reward edit/delete actions. |
| `manage users.png` | `lib/screens/admin/admin_users_screen.dart`, lines 30-80 | Admin user edit dialog. |
| `admin tickets opne cllosed reply.png` | `lib/screens/admin/admin_tickets_screen.dart`, lines 32-75 | Admin ticket reply/status dialog open. |

## Recommended Screenshot Order

1. Authentication: login, signup, guest login.
2. User features: home/events, event details, seats, shop, product details, checkout, profile/orders/messages.
3. Rewards: wheel, coins page, guest reward limitation.
4. Admin features: dashboard, manage events/products/reservations/reviews/rewards/users/tickets.

## Short Captions You Can Use

- Login and registration screens connect the user interface with backend authentication.
- Guest mode allows browsing but restricts actions such as bidding, checkout, and booking.
- The event module loads events, shows event details, and manages ticket checkout.
- Seat selection screens manage selected, reserved, VIP, and available seats.
- The shop module manages products, cart actions, checkout, and reward discounts.
- The profile module displays user information, bookings, orders, review codes, and support tickets.
- The wheel and coin reward modules implement gamification through spins, coins, and redeemable rewards.
- The admin module provides CRUD management for events, products, reservations, reviews, users, rewards, and support tickets.
