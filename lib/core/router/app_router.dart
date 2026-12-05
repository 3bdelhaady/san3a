import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../features/admin/admin_screens.dart';
import '../../features/auth/auth_screens.dart';
import '../../features/chat/chat_screens.dart';
import '../../features/craftsman/signup_screens.dart';
import '../../features/rating/rating_screen.dart';
import '../../features/craftsman/craftsman_screens.dart';
import '../../features/user/user_screens.dart';
import 'role_shell.dart';

/// Route paths. One place, so screens never hard-code strings.
class Routes {
  Routes._();

  static const welcome = '/';
  static String phone(Role r) => '/auth/phone/${r.name}';
  static String otp(Role r, String phone) => '/auth/otp/${r.name}/$phone';

  static const userHome = '/user/requests';
  static const userNewRequest = '/user/new';
  static String userRequest(String id) => '/user/requests/$id';
  static const userChats = '/user/chats';
  static const userProfile = '/user/profile';

  static const craftsmanHome = '/craftsman/requests';
  static String craftsmanRequest(String id) => '/craftsman/requests/$id';
  static const craftsmanSignup = '/craftsman/signup';
  static const craftsmanStatus = '/craftsman/status';
  static const craftsmanWork = '/craftsman/work';
  static const craftsmanChats = '/craftsman/chats';
  static const craftsmanProfile = '/craftsman/profile';

  static const adminHome = '/admin/dashboard';
  static const adminCraftsmen = '/admin/craftsmen';
  static const adminRequests = '/admin/requests';
  static const adminComplaints = '/admin/complaints';
  static const adminSettings = '/admin/settings';
  static const adminSpecialties = '/admin/specialties';
  static const adminAreas = '/admin/areas';

  /// Chat thread of one offer. Opened from any role, above the tab bar.
  static String chat(String offerId) => '/chat/$offerId';

  /// Rating screen of a finished job. Opened by the user and the craftsman.
  static String rate(String requestId) => '/rate/$requestId';

  /// Landing page of the signed-in account. A craftsman who is not approved
  /// yet lands on the registration or status screen instead of the requests.
  static String homeOf(AppState state) {
    switch (state.role!) {
      case Role.user:
        return userHome;
      case Role.craftsman:
        final c = state.currentCraftsman;
        if (c == null) return craftsmanSignup;
        return c.status == CraftsmanStatus.approved
            ? craftsmanHome
            : craftsmanStatus;
      case Role.admin:
        return adminHome;
    }
  }
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter buildRouter(AppState state) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.welcome,
    refreshListenable: state,
    redirect: (context, routerState) {
      final loc = routerState.matchedLocation;
      final role = state.role;
      final isAuth = loc == Routes.welcome || loc.startsWith('/auth');
      if (role == null) return isAuth ? null : Routes.welcome;
      final home = Routes.homeOf(state);
      if (isAuth) return home;
      // A signed-in account never enters another role's area.
      if (loc.startsWith('/user') && role != Role.user) return home;
      if (loc.startsWith('/craftsman') && role != Role.craftsman) return home;
      if (loc.startsWith('/admin') && role != Role.admin) return home;
      if ((loc.startsWith('/chat') || loc.startsWith('/rate')) &&
          role == Role.admin) {
        return home;
      }
      if (role == Role.craftsman) {
        final c = state.currentCraftsman;
        final approved = c?.status == CraftsmanStatus.approved;
        final onboarding =
            loc == Routes.craftsmanSignup || loc == Routes.craftsmanStatus;
        // Only approved craftsmen see requests, work and chats.
        if (!approved &&
            (loc.startsWith('/craftsman') && !onboarding ||
                loc.startsWith('/chat') ||
                loc.startsWith('/rate'))) {
          return home;
        }
        if (approved && onboarding) return home;
        // The signup form is for new and rejected craftsmen only.
        if (loc == Routes.craftsmanSignup &&
            c != null &&
            c.status != CraftsmanStatus.rejected) {
          return home;
        }
        if (loc == Routes.craftsmanStatus && c == null) return home;
      }
      return null;
    },
    routes: [
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: '/auth/phone/:role',
        builder: (_, s) => PhoneScreen(role: _role(s)),
      ),
      GoRoute(
        path: '/auth/otp/:role/:phone',
        builder: (_, s) =>
            OtpScreen(role: _role(s), phone: s.pathParameters['phone']!),
      ),
      GoRoute(
        path: '/rate/:requestId',
        parentNavigatorKey: _rootKey,
        builder: (_, s) =>
            RatingScreen(requestId: s.pathParameters['requestId']!),
      ),
      GoRoute(
        path: Routes.craftsmanSignup,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const CraftsmanSignupScreen(),
      ),
      GoRoute(
        path: Routes.craftsmanStatus,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const CraftsmanStatusScreen(),
      ),
      GoRoute(
        path: '/chat/:offerId',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => ChatScreen(offerId: s.pathParameters['offerId']!),
      ),

      // ---------------------------------------------------------- user
      GoRoute(
        path: Routes.userNewRequest,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const NewRequestScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => RoleShell(shell: shell, items: userNav),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.userHome,
                builder: (_, _) => const UserRequestsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, s) =>
                        UserRequestScreen(requestId: s.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.userChats,
                builder: (_, _) => const ChatsListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.userProfile,
                builder: (_, _) => const ProfileScreen(roleLabel: 'عميل'),
              ),
            ],
          ),
        ],
      ),

      // ----------------------------------------------------- craftsman
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => RoleShell(shell: shell, items: craftsmanNav),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.craftsmanHome,
                builder: (_, _) => const IncomingRequestsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, s) => CraftsmanRequestScreen(
                      requestId: s.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.craftsmanWork,
                builder: (_, _) => const MyWorkScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.craftsmanChats,
                builder: (_, _) => const ChatsListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.craftsmanProfile,
                builder: (_, _) => const ProfileScreen(roleLabel: 'صنايعي'),
              ),
            ],
          ),
        ],
      ),

      // -------------------------------------------------------- admin
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => RoleShell(shell: shell, items: adminNav),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminHome,
                builder: (_, _) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminCraftsmen,
                builder: (_, _) => const AdminCraftsmenScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminRequests,
                builder: (_, _) => const AdminRequestsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminComplaints,
                builder: (_, _) => const AdminComplaintsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminSettings,
                builder: (_, _) => const AdminSettingsScreen(),
              ),
              GoRoute(
                path: Routes.adminSpecialties,
                builder: (_, _) =>
                    const CatalogScreen(kind: CatalogKind.specialties),
              ),
              GoRoute(
                path: Routes.adminAreas,
                builder: (_, _) => const CatalogScreen(kind: CatalogKind.areas),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

Role _role(GoRouterState s) =>
    Role.values.firstWhere((r) => r.name == s.pathParameters['role']);

const userNav = [
  NavItem(Icons.assignment_outlined, Icons.assignment, 'طلباتي'),
  NavItem(Icons.chat_bubble_outline, Icons.chat_bubble, 'المحادثات'),
  NavItem(Icons.person_outline, Icons.person, 'حسابي'),
];

const craftsmanNav = [
  NavItem(Icons.inbox_outlined, Icons.inbox, 'الطلبات'),
  NavItem(Icons.work_outline, Icons.work, 'عملي'),
  NavItem(Icons.chat_bubble_outline, Icons.chat_bubble, 'المحادثات'),
  NavItem(Icons.person_outline, Icons.person, 'حسابي'),
];

const adminNav = [
  NavItem(Icons.dashboard_outlined, Icons.dashboard, 'الرئيسية'),
  NavItem(Icons.engineering_outlined, Icons.engineering, 'الصنايعية'),
  NavItem(Icons.assignment_outlined, Icons.assignment, 'الطلبات'),
  NavItem(Icons.report_outlined, Icons.report, 'الشكاوى'),
  NavItem(Icons.tune, Icons.tune, 'الإعدادات'),
];
