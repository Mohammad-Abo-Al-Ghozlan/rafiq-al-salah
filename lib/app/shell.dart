import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/adhkar/adhkar_screen.dart';
import '../features/home/home_screen.dart';
import '../features/my_duas/my_duas_screen.dart';
import '../features/prayer_times/ui/times_screen.dart';
import '../features/settings/more_screen.dart';
import 'icons.dart';
import 'strings.dart';

enum ShellTab { home, times, adhkar, myDuas, more }

final shellTabProvider = NotifierProvider<ShellTabController, ShellTab>(
  ShellTabController.new,
);

class ShellTabController extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.home;

  void select(ShellTab tab) => state = tab;
}

class Shell extends ConsumerWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(shellTabProvider);
    void select(ShellTab value) =>
        ref.read(shellTabProvider.notifier).select(value);

    return PopScope(
      canPop: tab == ShellTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(ShellTab.home);
      },
      child: Scaffold(
        body: IndexedStack(
          index: tab.index,
          children: const [
            HomeScreen(),
            TimesScreen(),
            AdhkarScreen(),
            MyDuasScreen(),
            MoreScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab.index,
          onDestinationSelected: (index) => select(ShellTab.values[index]),
          destinations: const [
            NavigationDestination(icon: Icon(AppIcons.house), label: S.home),
            NavigationDestination(icon: Icon(AppIcons.clock), label: S.times),
            NavigationDestination(icon: Icon(AppIcons.book), label: S.adhkar),
            NavigationDestination(icon: Icon(AppIcons.heart), label: S.myDuas),
            NavigationDestination(icon: Icon(AppIcons.more), label: S.more),
          ],
        ),
      ),
    );
  }
}
