import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'login.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  final FlutterSecureStorage secureStorage = const FlutterSecureStorage();

  bool showPassword = false;
  bool showPasswordConfirm = false;

  Future<void> register() async {
    String username = usernameController.text;
    String password = passwordController.text;
    String confirmPassword = confirmPasswordController.text;

    if (username.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Uzupełnij wszystkie pola')));
      return;
    }
    if (username.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login musi mieć minimum 6 znaków')));
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hasło musi mieć minimum 6 znaków')));
      return;
    }
    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hasła nie są takie same')));
      return;
    }
    bool alreadyExists = await secureStorage.containsKey(key: username);
    if (alreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ten login jest już zajęty')));
      return;
    }
    await secureStorage.write(key: username, value: password);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Zarejestrowano konto $username'))
    );
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => LoginPage(username: username)));
  }

  void navLogin() {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPage()));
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
              Icon(Icons.app_registration, size: 70, color: Theme.of(context).colorScheme.primary ),
              const SizedBox(height: 10),
              Text('Rejestracja', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary )),
              const SizedBox(height: 30),
              TextField(
                controller: usernameController,
                decoration: const InputDecoration(
                  labelText: 'Login',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person)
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
              TextField(
                controller: confirmPasswordController,
                obscureText: !showPasswordConfirm,
                decoration: InputDecoration(
                  labelText: 'Powtórz hasło',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(showPasswordConfirm ? Icons.visibility_off : Icons.visibility),
                    onPressed: () {
                      setState(() {
                        showPasswordConfirm = !showPasswordConfirm;
                      });
                    }
                  )
                )
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(15),
                    child: Text('Zarejestruj', style: TextStyle(fontSize: 18))
                  )
                )
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: navLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(15),
                    child: Text('Przejdz do logowania', style: TextStyle(fontSize: 18))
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