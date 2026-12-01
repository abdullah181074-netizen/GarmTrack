import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RegisterScreen extends StatefulWidget{
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}


class _RegisterScreenState extends State<RegisterScreen>{

  final _fullNameController = TextEditingController();

  final _garmentsNameController = TextEditingController();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedSector;

  final List<String> _sectors = ['Admin' , 'Cutting' , 'Sewing' , 'Packaging'];

  bool _obscurePassword = true;

  bool _isLoading = false;


  @override
  void dispose(){   //for clean the memory

    _fullNameController.dispose();
    _garmentsNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }


  Future<void> _handleRegister() async{
    final String fullName = _fullNameController.text.trim();
    final String garmentsName = _garmentsNameController.text.trim();
    final String email = _emailController.text.trim();
    final String password = _passwordController.text;
    final String? sector = _selectedSector;



    if(fullName.isEmpty || garmentsName.isEmpty || sector == null || password.isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill all fields'),
        backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }


    if(password.length < 6){
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password must be at least 6 characters'),
        backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }


    setState(()=> _isLoading = true);

    try{
      final UserCredential credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password
      );

      final User? user = credential.user;

      if(user != null){
        await user.updateDisplayName(fullName);

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
          'uid' : user.uid,
          'fullName' : fullName,
          'garmentsName' : garmentsName,
          'email' : email,
          'sector' : sector,
          'createdAt' : FieldValue.serverTimestamp(),
        });
      }

      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Account Created! Please Login'),
        backgroundColor: Color(0xFF15966A),
        ),
      );

      Navigator.pop(context);
    } on FirebaseAuthException catch(e) {
      String message = 'Auth error (${e.code}): ${e.message ?? 'Unknowwn error'}';
      if(e.code == 'email already in use'){
        message = 'An account with this email already exists';
      } else if(e.code == 'invalid email'){
        message = 'Please enter a valid email address';
      } else if(e.code == 'weak password'){
        message = 'Password is to weak.';
      } else if(e.code == 'operation not allowed'){
        message = 'Enable Email/Password sign-in in Firebase Console.';
      }


      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message) , backgroundColor: Colors.redAccent),
      );
    } catch (e){

      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error : $e'),
        backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if(mounted){
        setState(()=> _isLoading = false);
      }
    }
  }



  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: const Color(0xFF15966A),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [


            const SizedBox(height: 24),
            _buildTextField(
              controller: _fullNameController,
              hint : 'Full Name',
              icon : Icons.person_outline,
            ),

            const SizedBox(height: 16),
            _buildTextField(
                controller: _garmentsNameController,
                hint: 'Garments Name',
                icon: Icons.factory_outlined,
            ),

            const SizedBox(height: 16),
            _buildTextField(
              controller : _emailController,
              hint : 'Email/Phone',
              icon: Icons.email_outlined,
            ),

            const SizedBox(height: 16),
            _buildSectorDropdown(),

            const SizedBox(height: 16),
            _buildPasswordField(),

            const SizedBox(height: 24),
            _buildRegisterButton(),

            const SizedBox(height: 16),
            _buildLoginLink(),
          ],
        ),
      ),
    );
  }


  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  } ){

    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText : hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.grey.shade200,
        border:OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }


  Widget _buildSectorDropdown(){

    return DropdownButtonFormField<String>(
      value: _selectedSector,
      decoration: InputDecoration(
        hintText: 'Sector',
        prefixIcon: const Icon(Icons.badge_outlined),
        filled: true,
        fillColor: Colors.grey.shade200,
        border : OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:  BorderSide.none,
        ),
      ),
      items: _sectors.map((sector){
        return DropdownMenuItem(
          value: sector,
          child: Text(sector),
        );
      }).toList(),
      onChanged: (value){
        setState(() {
          _selectedSector = value;
        });
      },
    );
  }


  Widget _buildPasswordField(){
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      decoration: InputDecoration(
        hintText: 'Password',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(_obscurePassword ? Icons.visibility_off: Icons.visibility),
          onPressed: (){
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),

        filled: true,
        fillColor: Colors.grey.shade200,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }


  Widget _buildRegisterButton(){
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleRegister,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF15966A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),

        child: _isLoading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.white,
          ),
        )
        : const Text('Register' ,style : TextStyle(fontSize: 16, color: Colors.white)),
      ),
    );
  }



  Widget _buildLoginLink(){
    return Center(
      child: TextButton(
        onPressed: (){
          Navigator.pop(context);   //back to login page
        },
        child: RichText(
          text: const TextSpan(
            style: TextStyle(color: Colors.black87),
            children: [
              TextSpan(text: 'Already have an account?'),
              TextSpan(
                text: 'Login',
                style: TextStyle(color: Color(0xFF15966A), fontWeight:  FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

}
