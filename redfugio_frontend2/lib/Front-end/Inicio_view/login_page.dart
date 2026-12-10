import 'package:flutter/material.dart';
import 'package:redfugio_frontend2/Front-end/Admin_view/admin_page.dart';
import 'package:redfugio_frontend2/Front-end/home.dart';
import 'package:redfugio_frontend2/features/authentication/models/user_model.dart';
import 'package:provider/provider.dart';
import 'package:redfugio_frontend2/features/authentication/providers/auth_provider.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  static Widget pantallaTrasLogin(UserRole? role) {
    if (role == UserRole.admin) {
      return const Admin();
    }
    return const Home();
  }

  @override
  State<LoginPage> createState() => _LoginPageState();
}


class _LoginPageState extends State<LoginPage>{

  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _loginPresionado() async {
    //Validar formulario
    if (formKey.currentState!.validate()) {
      final authProvider = context.read<AuthProvider>();

      bool exito = await authProvider.login(
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      // Verificación por si el widget se desmontó
      if (!mounted) return;
      if (!exito){

      //mensaje de error de la API
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text(
            authProvider.errorMessage ?? 'Error al iniciar sesión. Inténtalo de nuevo.',
          ),
        ),
      );
    }
    }
  }

  @override
  Widget build(BuildContext context){

    final authProvider= context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 231, 231, 231),
      body: SafeArea(
        child: Center(
          child: Form(
            key: formKey,
            child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              Image.asset('assets/images/logoRedFugio.png',
                width: 100,
                height: 100,
                fit: BoxFit.contain,
              ),

              Text('Bienvenido!', 
                style:TextStyle(
                fontSize: 54),
              ),
              SizedBox(height: 10),
              Text('¡Te hemos extrañado!', 
                style: TextStyle(
                fontSize: 20,
                )
              ),
              SizedBox(height: 50),

//EMAIL
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 245, 245, 245),
                    border: Border.all(color: Colors.white),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20.0),
                    child: TextFormField(
                      controller: emailController,

                      validator: (valor) {
                        if(valor == null || valor.trim().isEmpty){
                          return 'Requerido';
                        }
                        if(!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(valor.trim())){
                          return 'Correo electrónico no válido';
                        }
                        return null;
                      },

                      decoration: InputDecoration(
                      border: InputBorder.none, 
                      hintText: 'Email',
                    ),
                                ),
                  ),
                    
                ),
              ),
              
              SizedBox(height: 10),

 //CONTRASEÑA
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 245, 245, 245),
                    border: Border.all(color: Colors.white),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20.0),
                    child: TextFormField(
                      controller: passwordController,
                      obscureText: true,

                      validator: (valor) {
                        if(valor == null || valor.trim().isEmpty){
                          return 'Requerido';
                        }
                        return null;
                      },

                      decoration: InputDecoration(
                        border: InputBorder.none, 
                        hintText: 'Password',
                      ),

                    ),
                  ),
                ),
              ),
              
            SizedBox(height: 10),

//BOTON INICIO SESION
              Padding(
              padding: const EdgeInsetsGeometry.symmetric(horizontal: 25),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                onPressed: authProvider.isLoading ? null : _loginPresionado, 
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 252, 110, 100),
                  padding: EdgeInsets.all(20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Iniciar sesión',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 18
                  ),)),
              ),),

            SizedBox(height: 10),

//LINK CREAR CUENTA
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('¿Aún no tienes cuenta?',  
                    style: TextStyle(
                    fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(onPressed: (){
                  Navigator.pushNamed(context, '/signUp');
                    }, 
                  child: const Text('Crear cuenta')
                  ),
                ],
              ) 
        ],),
          ),
        )
      )
    );
  }
}