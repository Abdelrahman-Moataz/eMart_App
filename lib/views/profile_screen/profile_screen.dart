import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/auth_controller.dart';
import 'package:emart/controllers/profile_controller.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/appearance.dart';
import 'package:emart/services/push.dart';
import 'package:emart/services/language.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/services/image_helper.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
import 'package:emart/views/chat_screen/messaging_screen.dart';
import 'package:emart/views/order_screen/order_screen.dart';
import 'package:emart/views/profile_screen/edite_profile_name.dart';
import 'package:emart/views/profile_screen/edited_profile_image.dart';
import 'package:emart/views/profile_screen/edited_profile_password.dart';
import 'package:emart/views/wishlist_screen/wishlist_screen.dart';
import 'package:emart/widgets_common/bg_widget.dart';
import 'package:emart/widgets_common/sign_in_required.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:emart/services/doc.dart';

/// The shopper's account.
///
/// Everything sits on the brand gradient inside white cards with ink text. The
/// screen used to print white labels onto a white background, so none of it
/// could be read.
class ProfileScreen extends StatelessWidget {
  ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (signedInUser == null) {
      return SignInRequired(what: 'Your account');
    }
    final ProfileController controller = Get.put(ProfileController());

    return bgWidget(
      Scaffold(
        backgroundColor: Colors.transparent,
        body: StreamBuilder(
          stream: FireStoreServices.getUser(signedInUser!.uid),
          builder: (context,
              AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
            if (!snapshot.hasData) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(whiteColor),
                ),
              );
            }
            final data =
                snapshot.data!.isEmpty ? null : snapshot.data!.first;
            final String name = docText(data, 'name');

            return FutureBuilder(
              future: FireStoreServices.getCounts(),
              builder: (context, AsyncSnapshot countsSnapshot) {
                final List<int> counts = countsSnapshot.hasData
                    ? (countsSnapshot.data as List)
                        .map((e) => int.tryParse('$e') ?? 0)
                        .toList()
                    : [];

                return ProfileBody(
                  name: name,
                  email: docText(data, 'email'),
                  imageUrl: docText(data, 'image_url'),
                  counts: counts,
                  onLogout: () async {
                    await Get.put(AuthController()).signOutMethod(context);
                    Get.offAll(() => LoginScreen());
                  },
                  onLanguage: () => chooseLanguage(context),
                  onOrders: () => Get.to(() => OrdersScreen()),
                  onWishlist: () => Get.to(() => const WishListScreen()),
                  onMessages: () => Get.to(() => const MessagesScreen()),
                  onChangePicture: () {
                    controller.nameController.text = name;
                    Get.to(() => EditProfileImage(data: data));
                  },
                  onChangeName: () {
                    controller.nameController.text = name;
                    Get.to(() => EditProfileName(data: data));
                  },
                  onChangePassword: () {
                    controller.nameController.text = name;
                    Get.to(() => EditProfilePassword(data: data));
                  },
                  onAppearance: () => chooseAppearance(context),
                  onNotifications: () => Push.askFromSettings(context),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// The account layout, split out so it can be rendered with sample data for
/// screenshots and previews without a signed-in user.
class ProfileBody extends StatelessWidget {
  const ProfileBody({
    Key? key,
    required this.name,
    required this.email,
    required this.imageUrl,
    this.counts = const [],
    required this.onLogout,
    required this.onLanguage,
    required this.onOrders,
    required this.onWishlist,
    required this.onMessages,
    required this.onChangePicture,
    required this.onChangeName,
    required this.onChangePassword,
    required this.onAppearance,
    required this.onNotifications,
  }) : super(key: key);

  final String name;
  final String email;
  final String imageUrl;

  /// Cart, wishlist and order counts. Empty means "still loading".
  final List<int> counts;

  final VoidCallback onLogout;
  final VoidCallback onLanguage;
  final VoidCallback onOrders;
  final VoidCallback onWishlist;
  final VoidCallback onMessages;
  final VoidCallback onChangePicture;
  final VoidCallback onChangeName;
  final VoidCallback onChangePassword;
  final VoidCallback onAppearance;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    // Material so the screen works on its own (previews, tests) as well as
    // inside the app's Scaffold.
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: onBrand, width: 2),
                ),
                child: ClipOval(
                  child: imageUrl.isEmpty
                      ? Image.asset(emptyProfile,
                          width: 62, height: 62, fit: BoxFit.cover)
                      : avatarImage(imageUrl, width: 62, height: 62),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? tr('Your account') : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ordbek.title
                          .copyWith(color: onBrand, fontSize: 19),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ordbek.caption
                          .copyWith(color: onBrand.withOpacity(0.8)),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr('Language'),
                onPressed: onLanguage,
                icon: Icon(Icons.language, color: onBrand, size: 20),
              ),
              IconButton(
                tooltip: tr('Logout'),
                onPressed: onLogout,
                icon:
                    Icon(Icons.logout_rounded, color: onBrand, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _CountCard(
                value: counts.length > 0 ? '${counts[0]}' : '-',
                label: tr('In your cart'),
                icon: Icons.shopping_cart_rounded,
              ),
              const SizedBox(width: 10),
              _CountCard(
                value: counts.length > 1 ? '${counts[1]}' : '-',
                label: tr('In your wishlist'),
                icon: Icons.favorite_rounded,
              ),
              const SizedBox(width: 10),
              _CountCard(
                value: counts.length > 2 ? '${counts[2]}' : '-',
                label: tr('Your orders'),
                icon: Icons.receipt_long_rounded,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Card(
            children: [
              _Row(
                  icon: Icons.receipt_long_rounded,
                  label: tr('Your orders'),
                  onTap: onOrders),
              _Row(
                  icon: Icons.favorite_rounded,
                  label: tr('Your wishlist'),
                  onTap: onWishlist),
              _Row(
                  icon: Icons.chat_bubble_rounded,
                  label: tr('Messages'),
                  onTap: onMessages),
              _Row(
                  icon: Icons.brightness_6_outlined,
                  label: tr('Appearance'),
                  onTap: onAppearance),
              _Row(
                  icon: Icons.notifications_none_rounded,
                  label: tr('Notifications'),
                  onTap: onNotifications),
            ],
          ),
          const SizedBox(height: 14),
          _Card(
            children: [
              _Row(
                  icon: Icons.photo_camera_rounded,
                  label: tr('Change picture'),
                  onTap: onChangePicture),
              _Row(
                  icon: Icons.person_rounded,
                  label: tr('Change Name'),
                  onTap: onChangeName),
              _Row(
                  icon: Icons.lock_rounded,
                  label: tr('Change Password'),
                  onTap: onChangePassword),
            ],
          ),
          ],
        ),
      ),
    );
  }
}

/// A white card with the app's corner radius and shadow.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: Ordbek.cardRadius,
        boxShadow: Ordbek.softShadow,
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              const Divider(height: 1, thickness: 1, color: Color(0xFFEDF1F0)),
          ],
        ],
      ),
    );
  }
}

/// One tappable line inside a card.
class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: Ordbek.cardRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: brandSoft,
                borderRadius: BorderRadius.all(Radius.circular(11)),
              ),
              child: Icon(icon, size: 18, color: brandColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ordbek.body
                    .copyWith(color: inkColor, fontWeight: FontWeight.w500),
              ),
            ),
            Icon(Icons.chevron_left, size: 20, color: fontGrey),
          ],
        ),
      ),
    );
  }
}

/// The three counters under the header.
class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: whiteColor,
          borderRadius: Ordbek.cardRadius,
          boxShadow: Ordbek.softShadow,
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: brandColor),
            const SizedBox(height: 6),
            Text(value,
                style: Ordbek.title.copyWith(fontSize: 17, color: inkColor)),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: Ordbek.caption.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
