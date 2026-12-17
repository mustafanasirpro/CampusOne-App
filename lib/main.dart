import 'package:material_ui/material_ui.dart';

import 'database_helper.dart';
import 'firebase_backend.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CampusOneApp());
}

class CampusOneApp extends StatefulWidget {
  const CampusOneApp({super.key});

  @override
  State<CampusOneApp> createState() => _CampusOneAppState();
}

class _CampusOneAppState extends State<CampusOneApp> {
  bool loading = true;
  String? startupError;
  Map<String, Object?>? user;

  @override
  void initState() {
    super.initState();
    loadUser();
  }

  Future<void> loadUser() async {
    try {
      await FirebaseBackend.initialize();
      if (FirebaseBackend.enabled) {
        await FirebaseBackend.auth.authStateChanges().first;
      }
      final savedUser = await DatabaseHelper.instance.currentUser();
      if (!mounted) return;
      setState(() {
        user = savedUser;
        startupError = null;
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        startupError = error.toString();
        loading = false;
      });
    }
  }

  Future<void> logout() async {
    await DatabaseHelper.instance.signOut();
    if (mounted) setState(() => user = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusOne',
      debugShowCheckedModeBanner: false,
      theme: campusTheme(),
      home: loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : startupError != null
          ? Scaffold(
              appBar: AppBar(title: const Text('Startup error')),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48),
                      const SizedBox(height: 16),
                      const Text('Could not start CampusOne.'),
                      const SizedBox(height: 12),
                      SelectableText(startupError!),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            loading = true;
                            startupError = null;
                          });
                          loadUser();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : user == null
          ? LoginScreen(onLogin: (value) => setState(() => user = value))
          : HomeScreen(user: user!, onLogout: logout),
    );
  }
}
