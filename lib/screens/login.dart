import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constant.dart';
import '../state/session_state.dart';
import '../widgets/login/dots.dart';
import '../widgets/login/introPage.dart';
import '../widgets/login/riderName.dart';



/// Swipeable intro pages, then a last page that asks for the courier's name.
/// The big button says "Next" until the last page, where it says "Get started".
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const _intro = [
    IntroData(Icons.list_alt, "See today's deliveries",
        'The address, what is due, and a button to call the customer. Nothing else.'),
    IntroData(Icons.cloud_off, 'Works in dead zones',
        'Tap Delivered with no signal. It is saved on your phone and sent when you are back online.'),
  ];
  static const _slide = Duration(milliseconds: 250);

  final PageController _pages = PageController();
  final TextEditingController _name = TextEditingController();
  int _index = 0;
  String? _error;
  bool _busy = false;

  int get _count => _intro.length + 1; // intro pages + the name page
  bool get _isLast => _index == _count - 1;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  void _next() => _pages.nextPage(duration: _slide, curve: Curves.easeOut);

  void _skip() =>
      _pages.animateToPage(_count - 1, duration: _slide, curve: Curves.easeOut);

  Future<void> _submit() async {
    if (_busy) return; // a second tap does nothing
    final problem = SessionState.validate(_name.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    // On success the AuthGate swaps this screen for the list.
    await context.read<SessionState>().signIn(_name.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F3),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  for (final p in _intro) IntroPage(p),
                  NamePage(
                    controller: _name,
                    error: _error,
                    busy: _busy,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmit: _submit,
                  ),
                ],
              ),
            ),
            Dots(count: _count, index: _index),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: FilledButton(
                key: _isLast ? const Key('get-started') : const Key('next'),
                onPressed: _busy ? null : (_isLast ? _submit : _next),
                child: Text(_isLast ? 'Get started' : 'Next'),
              ),
            ),
            // Always takes up the space, so the button does not jump.
            SizedBox(
              height: 56,
              child: _isLast
                  ? null
                  : TextButton(
                key: const Key('skip'),
                onPressed: _skip,
                child: const Text('Skip'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}





