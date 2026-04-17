import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BottomNavShell extends StatelessWidget {
  final Widget child;
  const BottomNavShell({super.key, required this.child});

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/combos')) return 1;
    if (location.startsWith('/matches')) return 2;
    if (location.startsWith('/meta')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0; // /launch
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF161B22),
        indicatorColor: const Color(0xFF00B4D8).withOpacity(0.2),
        selectedIndex: _currentIndex(context),
        onDestinationSelected: (i) {
          switch (i) {
            case 0: context.go('/launch'); break;
            case 1: context.go('/combos'); break;
            case 2: context.go('/matches'); break;
            case 3: context.go('/meta'); break;
            case 4: context.go('/profile'); break;
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.bolt), label: 'Launch'),
          NavigationDestination(icon: Icon(Icons.sports_martial_arts), label: 'Combos'),
          NavigationDestination(icon: Icon(Icons.emoji_events), label: 'Matches'),
          NavigationDestination(icon: Icon(Icons.leaderboard), label: 'Meta'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
