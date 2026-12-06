// Main App Widget
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/auth/domain/auth_state.dart';
import 'package:boilielab_mobile/src/features/auth/presentation/login_screen.dart';
import 'package:boilielab_mobile/src/features/auth/presentation/register_screen.dart';
import 'package:boilielab_mobile/src/features/recipes/presentation/recipe_list_screen.dart';
import 'package:boilielab_mobile/src/features/recipes/presentation/recipe_detail_screen.dart';
import 'package:boilielab_mobile/src/features/recipes/presentation/recipe_form_screen.dart';
import 'package:boilielab_mobile/src/features/ingredients/presentation/ingredient_list_screen.dart';
import 'package:boilielab_mobile/src/features/ingredients/presentation/ingredient_form_screen.dart';
import 'package:boilielab_mobile/src/features/sessions/presentation/session_list_screen.dart';
import 'package:boilielab_mobile/src/features/sessions/presentation/session_form_screen.dart';
import 'package:boilielab_mobile/src/features/sync/presentation/sync_screen.dart';
import 'package:boilielab_mobile/src/features/sync/presentation/sync_history_screen.dart';
import 'package:boilielab_mobile/src/features/sync/presentation/sync_queue_screen.dart';
import 'package:boilielab_mobile/src/features/sync/presentation/sync_conflicts_screen.dart';
import 'package:boilielab_mobile/src/app/routes.dart';
import 'package:boilielab_mobile/src/shared/widgets/loading_overlay.dart';

class BoilieLabApp extends ConsumerWidget {
  const BoilieLabApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      title: 'BoilieLab',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      darkTheme: _buildDarkTheme(),
      themeMode: ThemeMode.system,
      initialRoute: AppRoutes.login,
      routes: {
        AppRoutes.login: (context) => const LoginScreen(),
        AppRoutes.register: (context) => const RegisterScreen(),
        AppRoutes.home: (context) => const HomeScreen(),
        AppRoutes.recettes: (context) => const RecipeListScreen(),
        AppRoutes.recetteDetail: (context) {
          final id = ModalRoute.of(context)!.settings.arguments as int;
          return RecipeDetailScreen(recipeId: id);
        },
        AppRoutes.recetteCreate: (context) => const RecipeFormScreen(),
        AppRoutes.recetteEdit: (context) {
          final id = ModalRoute.of(context)!.settings.arguments as int;
          return RecipeFormScreen(recipeId: id);
        },
        AppRoutes.ingredients: (context) => const IngredientListScreen(),
        AppRoutes.ingredientCreate: (context) => const IngredientFormScreen(),
        AppRoutes.ingredientEdit: (context) {
          final id = ModalRoute.of(context)!.settings.arguments as int;
          return IngredientFormScreen(ingredientId: id);
        },
        AppRoutes.sessions: (context) => const SessionListScreen(),
        AppRoutes.sessionCreate: (context) => const SessionFormScreen(),
        AppRoutes.sessionEdit: (context) {
          final id = ModalRoute.of(context)!.settings.arguments as int;
          return SessionFormScreen(sessionId: id);
        },
        AppRoutes.sync: (context) => const SyncScreen(),
        AppRoutes.syncHistory: (context) => const SyncHistoryScreen(),
        AppRoutes.syncQueue: (context) => const SyncQueueScreen(),
        AppRoutes.syncConflicts: (context) => const SyncConflictsScreen(),
      },
      onGenerateRoute: (settings) {
        // Handle protected routes
        final protectedRoutes = [
          AppRoutes.home,
          AppRoutes.recettes,
          AppRoutes.recetteDetail,
          AppRoutes.recetteCreate,
          AppRoutes.recetteEdit,
          AppRoutes.ingredients,
          AppRoutes.ingredientCreate,
          AppRoutes.ingredientEdit,
          AppRoutes.sessions,
          AppRoutes.sessionCreate,
          AppRoutes.sessionEdit,
          AppRoutes.sync,
          AppRoutes.syncHistory,
          AppRoutes.syncQueue,
          AppRoutes.syncConflicts,
          AppRoutes.settings,
          AppRoutes.profile
        ];

        if (protectedRoutes.contains(settings.name) && authState is! AuthAuthenticated) {
          return MaterialPageRoute(builder: (_) => const LoginScreen());
        }
        return null;
      },
      builder: (context, child) {
        return LoadingOverlay(child: child!);
      },
    );
  }

  ThemeData _buildTheme() {
    const primaryColor = Color(0xFF2E7D32);
    const secondaryColor = Color(0xFF1B5E20);

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        primary: primaryColor,
        secondary: secondaryColor,
        surface: Colors.white,
        background: const Color(0xFFF5F5F5),
        error: Colors.red,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red[300]!),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    const primaryColor = Color(0xFF4CAF50);
    const secondaryColor = Color(0xFF66BB6A);

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.dark,
        primary: primaryColor,
        secondary: secondaryColor,
        surface: const Color(0xFF1E1E1E),
        background: const Color(0xFF121212),
        error: Colors.red[300]!,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFF1E1E1E),
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: const Color(0xFF2C2C2C),
      ),
    );
  }
}

// HomeScreen with bottom navigation
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    RecipeListScreen(),
    IngredientListScreen(),
    SessionListScreen(),
    SyncScreen(),
  ];

  final List<BottomNavigationBarItem> _navItems = const [
    BottomNavigationBarItem(
      icon: Icon(Icons.menu_book),
      activeIcon: Icon(Icons.menu_book_rounded),
      label: 'Recettes',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.inventory_2),
      activeIcon: Icon(Icons.inventory_2_rounded),
      label: 'Ingrédients',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.waves),
      activeIcon: Icon(Icons.waves_rounded),
      label: 'Sessions',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.cloud_sync),
      activeIcon: Icon(Icons.cloud_sync_rounded),
      label: 'Sync',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(authStateProvider);
        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) => setState(() => _currentIndex = index),
            destinations: _navItems.map((item) => NavigationDestination(
              icon: item.icon,
              selectedIcon: item.activeIcon ?? item.icon,
              label: item.label ?? '',
            )).toList(),
          ),
          floatingActionButton: _currentIndex < 3 ? FloatingActionButton.extended(
            onPressed: _onFabPressed,
            icon: const Icon(Icons.add),
            label: Text(_fabLabel),
          ) : null,
        );
      },
    );
  }

  String get _fabLabel {
    switch (_currentIndex) {
      case 0: return 'Nouvelle recette';
      case 1: return 'Nouvel ingrédient';
      case 2: return 'Nouvelle session';
      default: return '';
    }
  }

  void _onFabPressed() {
    switch (_currentIndex) {
      case 0:
        Navigator.pushNamed(context, AppRoutes.recetteCreate);
        break;
      case 1:
        Navigator.pushNamed(context, AppRoutes.ingredientCreate);
        break;
      case 2:
        Navigator.pushNamed(context, AppRoutes.sessionCreate);
        break;
    }
  }
}