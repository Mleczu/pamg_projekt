import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'register.dart';
import 'map.dart';

class LoginPage extends StatefulWidget {
  final String? username;

  const LoginPage({super.key, this.username});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FlutterSecureStorage secureStorage = const FlutterSecureStorage();

  bool showPassword = false;

  @override
  void initState() {
    super.initState();
    if (widget.username != null) {
      usernameController.text = widget.username!;
    }
  }

  Future<void> login() async {
    String username = usernameController.text;
    String password = passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Uzupełnij wszystkie pola')));
      return;
    }
    String? validPassword = await secureStorage.read(key: username);
    if (validPassword == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Konto nie istnieje')));
      return;
    }
    if (password != validPassword) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nieprawidłowe hasło')));
      return;
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MapPage()));
  }

  void navRegister() {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const RegisterPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.login_outlined, size: 70, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 10),
              Text('Logowanie', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary )),
              const SizedBox(height: 30),
              TextField(
                controller: usernameController,
                decoration: const InputDecoration(
                  labelText: 'Login',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: passwordController,
                obscureText: !showPassword,
                decoration: InputDecoration(
                  labelText: 'Haslo',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(showPassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () {
                      setState(() {
                        showPassword = !showPassword;
                      });
                    }
                  )
                )
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  onPressed: login,
                  child: const Padding(
                    padding: EdgeInsets.all(15),
                    child: Text('Zaloguj', style: TextStyle(fontSize: 18))
                  )
                )
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: navRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(15),
                    child: Text('Przejdz do rejestracji', style: TextStyle(fontSize: 18))
                  )
                )
              )
            ]
          )
        )
      )
    );
  }
}