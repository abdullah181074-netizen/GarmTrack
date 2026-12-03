import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:garmentstrack/cost_calculator.dart';

class CostElement{
  String name;
  //String size;
  double amount;
  late TextEditingController controller;

  CostElement({required this.name ,required this.amount}){
    controller = TextEditingController(text: amount > 0 ? amount.toStringAsFixed(0): '');
  }
}



class SavedProductCost{
  final String id;
  final String productName;
  final int totalQuantity;
  final double totalCost;
  final double costPerPis;
  final List<CostElement> costBreakdown;


  SavedProductCost({
    required this.id,
    required this.productName,
    required this.totalQuantity,
    required this.totalCost,
    required this.costPerPis,
    required this.costBreakdown,
});


  Map<String , dynamic> toMap(){
    return{
      'id' : id,
      'productName' : productName,
      'totalQuantity' : totalQuantity,
      'totalCost' : totalCost,
      'costPerPis' : costPerPis,

      'costBreakdown' : costBreakdown.map((item){
        return{
          'name' : item.name,
          'amount' : item.amount,
        };
      }).toList(),

      //'createdAt' : FieldValue.serverTimestamp(),
    };
  }


  /* SavedProductCost.fromMap(String id , Map<String , dynamic> map){

    return SavedProductCost(
        id: id,
        productName: map['productName'] ?? '',
        totalQuantity: map['totalQuantity'] ?? 0,
        totalCost: (map['totalCost'] as num).toDouble(),
        costPerPis: (map['costPerPis'] as num).toDouble(),
        costBreakdown: (map['costBreakdown'] as List? ?? []).map((item){
          return CostElement(
              name: item['name'] ?? '',
              amount: (item['amount'] as num).toDouble(),
          );
        }).toList(),
    );

    */




  factory SavedProductCost.fromMap(
      String id,
      Map<String, dynamic> map,
      ) {
    double getDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();

      return double.tryParse(value.toString()) ?? 0.0;
    }

    int getInt(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toInt();

      return int.tryParse(value.toString()) ?? 0;
    }

    final List<dynamic> breakdown =
    map['costBreakdown'] is List
        ? map['costBreakdown']
        : [];

    return SavedProductCost(
      id: id,
      productName: map['productName']?.toString() ?? '',
      totalQuantity: getInt(map['totalQuantity']),
      totalCost: getDouble(map['totalCost']),

      // Supports both old and new field names
      costPerPis: getDouble(
        map['costPerPis'] ?? map['CostPerPis'],
      ),

      costBreakdown: breakdown.map((item) {
        final itemData = Map<String, dynamic>.from(item);

        return CostElement(
          name: itemData['name']?.toString() ?? '',
          amount: getDouble(itemData['amount']),
        );
      }).toList(),
    );
  }
}


//list to store saved product across screen
List<SavedProductCost> globalSavedProducts = [];


class PrductCostListScreen extends StatefulWidget{

  const PrductCostListScreen({super.key});

  @override
  State<PrductCostListScreen> createState()=> ProductCostListScreenState();
}

class ProductCostListScreenState extends State<PrductCostListScreen>{

  static const primaryColor = Color(0xFF15966A);
  String searchQuery = '';

  bool isLoading = true;
  String? loadError;


  CollectionReference<Map<String , dynamic>> get productCostCollection{

    final user = FirebaseAuth.instance.currentUser;

    if(user == null){
      throw Exception('User is not Logged in');
    }

    return FirebaseFirestore.instance.collection('users').doc(user.uid).collection('productCosts');
  }


  Future<void> loadProducts() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('User is not logged in');
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      final List<dynamic> savedData = data?['productCosts'] ?? [];

      final products = savedData.map((item) {
        final productData = Map<String, dynamic>.from(item);

        return SavedProductCost.fromMap(
          productData['id']?.toString() ?? '',
          productData,
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        globalSavedProducts = products;
        isLoading = false;
        loadError = null;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        loadError = e.toString();
      });

      debugPrint('Error loading products: $e');
    }
  }


  @override
  void initState(){
    super.initState();
    loadProducts();
  }

  @override
  Widget build(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    final filteredProducts = globalSavedProducts.where((product){
      return product.productName.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 20),

        child: FloatingActionButton.extended(
          onPressed: ()async{
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => AddProductCostScreen()),
            );
            await loadProducts();
          },
          backgroundColor: primaryColor,
          icon: Icon(Icons.add, color: Colors.white),
          label: const Text("New Costing", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),



      body: SafeArea(
        child: Column(
          children: [

            //searchBar Container

            Container(
              color: Theme.of(context).cardColor,

              padding: const EdgeInsets.all(16.0),

              child: TextField(
                onChanged: (val) => setState(()=> searchQuery = val),
                decoration: InputDecoration(
                  hintText: "Search Product...",
                  hintStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),

                  filled: true,

                  fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,

                  contentPadding: const EdgeInsets.symmetric(vertical: 0),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: primaryColor, width: 1.5),

                  ),
              ),
             ),
            ),

            Divider(height: 1, color: Colors.grey.withOpacity(0.15)),

            //Saved Product list

            Expanded(
                child: isLoading ? const Center(
                  child: CircularProgressIndicator(),
                ) : loadError != null
                      ? Center(
                          child: Text('Error: $loadError'),
                )

                : filteredProducts.isEmpty ? const Center(
                  child: Text("No product Cost Found"),
                )
                :
                    ListView.builder(

                        padding: const EdgeInsets.all(16),

                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index){
                          final product = filteredProducts[index];

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.withOpacity(0.15)),

                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.02),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),


                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),

                              title: Text(
                                product.productName,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: onSurface),
                              ),

                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),

                                child: Text(
                                  "Quantity: ${product.totalQuantity} pcs",
                                  style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 12),
                                ),
                              ),

                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDDF5E8),
                                  borderRadius: BorderRadius.circular(8),
                                ),

                                child: Text(
                                  "Cost Per Pis: ৳${product.costPerPis.toStringAsFixed(1)}",
                                  style: TextStyle(color: isDark ? primaryColor : Colors.black87, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ),


                              onTap: (){
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => ProductDetailScreen(product: product),
                                  ),
                                );
                              },
                            ),

                          );
                        },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}




class AddProductCostScreen extends StatefulWidget{
  const AddProductCostScreen({super.key});


  @override
  State<AddProductCostScreen> createState()=> AddProductCostScreenState();
}


class AddProductCostScreenState extends State<AddProductCostScreen>{
  static const primaryColor = Color(0xFF15966A);


  //each new costing start with fresh text field
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController totalQuantityController = TextEditingController();


  //No previous cost show in the screen
  List<CostElement> costElements = [];

  bool isSaving = false;


  double get totalCost{
    double sum = 0.0;

    for(var element in costElements){
      sum += element.amount;
    }
    return sum;
  }


  double get costPerPis{
    int totalQty = int.tryParse(totalQuantityController.text) ?? 0;

    return totalQty > 0 ? (totalCost / totalQty) : 0.0;
  }


  void addCostElementDialog(){


    final nameController = TextEditingController();
    final amountController = TextEditingController();


    showDialog(
      context: context,
      builder: (ctx){

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),

          title: const Text("Add Cost Item", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.sentences,

                decoration: InputDecoration(
                  labelText: "Element Name",
                  hintText: "e.g Febric , Button , Printing",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: "Total Cost (BDT)",
                  prefixText: "৳",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),

          actions: [
            TextButton(
                onPressed: ()=> Navigator.pop(ctx),
                child: const Text("Cancel" , style: TextStyle(color: Colors.grey)),
            ),

            ElevatedButton(

                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: (){
                  if(nameController.text.isNotEmpty){
                    final amount = double.tryParse(amountController.text) ?? 0.0;

                    setState(() {
                      costElements.add(CostElement(name: nameController.text.trim(), amount: amount));
                    });

                    Navigator.pop(ctx);
                  }
                },
                child: const Text("Add" , style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }


  void removeCostElement(int index){
    setState(() {
      costElements[index].controller.dispose();
      costElements.removeAt(index);
    });
  }


  @override
  Widget build(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).cardColor,

      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0.5,
        title:  Text(
          "Cost Calculator",
          style: TextStyle(color: onSurface, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        "Product Information",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: onSurface),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: productNameController,
                        decoration: InputDecoration(
                          labelText: "Product Name",
                          filled: true,
                          fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: totalQuantityController,
                        keyboardType: TextInputType.number,

                        onChanged: (val) => setState(() {}),

                        decoration: InputDecoration(
                          labelText: "Total Quantity (Pcs)",

                          filled: true,
                          fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),



                const SizedBox(height: 20),

                //cost Breakdown

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [

                    Text(
                        "Cost BreakDown",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: onSurface,
                        ),
                    ),

                    OutlinedButton.icon(

                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          side: BorderSide(color: primaryColor.withOpacity(0.4)),

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(8),
                          ),

                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),

                        onPressed: addCostElementDialog,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text("Add Cost Item" , style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),


                const SizedBox(height: 10),


                //Dynamic cost List

                if(costElements.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),

                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),

                  child: Center(
                    child: Text("No cost items added yet. Tap '+ Add Cost Item' to start.",
                    style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 13),
                    ),
                  ),
                )

                else
                  ListView.builder(

                      shrinkWrap: true,

                      physics: const NeverScrollableScrollPhysics(),

                      itemCount: costElements.length,
                      itemBuilder: (context, index){

                        final item = costElements[index];

                        return Container(
                          key: ValueKey(item),

                          margin: const EdgeInsets.only(bottom: 8),

                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),

                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,

                            borderRadius: BorderRadius.circular(12),

                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),

                          child: Row(

                            children: [
                              Expanded(
                                  flex: 3,
                                  child: Text(
                                    item.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                  ),
                              ),

                              Expanded(
                                  flex: 1,
                                  child: TextField(
                                    controller: item.controller,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    textAlign: TextAlign.right,

                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),

                                    decoration: const InputDecoration(
                                      prefixText: "৳ ",
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),

                                    onChanged: (val){
                                      setState(() {
                                        item.amount = double.tryParse(val) ?? 0.0;
                                      });
                                    },
                                  ),
                              ),

                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                onPressed: ()=> removeCostElement(index),
                              ),

                            ],
                          ),
                        );
                      },
                  ),


                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(18),

                  decoration: BoxDecoration(
                    color: isDark ? primaryColor.withOpacity(0.16) : const Color(0xFFDDF5E8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: primaryColor.withOpacity(0.3)),
                  ),

                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,

                        children: [
                          Text(
                            "Total Manufacturing Cost: ",
                            style: TextStyle(
                              fontSize: 14,
                              color: onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),


                          Text(
                            "৳ ${totalCost.toStringAsFixed(2)}",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: onSurface),
                          ),
                        ],
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Divider(color: Colors.grey, height: 1),
                      ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,

                        children: [

                          const Text(
                            "Cost Per Pcs: ",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryColor),
                          ),

                          Text(
                            "৳ ${costPerPis.toStringAsFixed(2)}",
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryColor),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),


                const SizedBox(height: 20),


                //save Button

                SizedBox(
                  width: double.infinity,
                  height: 50,

                  child: ElevatedButton.icon(

                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),

                      onPressed: isSaving ? null : () async{

                        if(productNameController.text.trim().isEmpty){
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Please Enter a product Name !'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        if(isSaving) return;

                        setState(() {
                          isSaving = true;
                        });


                        try{

                          final user = FirebaseAuth.instance.currentUser;

                          if(user == null){
                            throw Exception('Please login first');
                          }

                          final productId = DateTime.now().millisecondsSinceEpoch.toString();

                          final newSavedProduct = SavedProductCost(
                            id: productId,
                            productName: productNameController.text.trim(),
                            totalQuantity: int.tryParse(totalQuantityController.text) ?? 1 ,
                            totalCost: totalCost,
                            costPerPis: costPerPis,
                            costBreakdown: costElements.map((item){
                              return CostElement(
                                  name: item.name,
                                  amount: item.amount,
                              );
                            }).toList(),
                          );

                         // await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('productCosts').doc(productId).set(newSavedProduct.toMap());

                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .set({
                            'productCosts': FieldValue.arrayUnion([
                              newSavedProduct.toMap(),
                            ]),
                          }, SetOptions(merge: true));

                          if(!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Successfully saved cost for '${newSavedProduct.productName}' !"),
                              backgroundColor: primaryColor,
                            ),
                          );

                          Navigator.pop(context);

                        } catch (e) {
                          if(!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to save: $e'),
                            backgroundColor: Colors.redAccent,
                            ),
                          );
                        } finally {
                          if(mounted){
                            setState(() {
                              isSaving = false;
                            });
                          }
                        }
                      },
                      icon: const Icon(Icons.save, color: Colors.white),
                      label:  Text(
                        isSaving ? "Saving...": "Save",
                        style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                  ),
                )
              ],
            )
          )
      )

    );
  }
}



class ProductDetailScreen extends StatelessWidget {
  final SavedProductCost product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF15966A);

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).cardColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0.5,
        title: Text(
          product.productName,
          style: const TextStyle(color: Colors.black87, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? primaryColor.withOpacity(0.16) : const Color(0xFFDDF5E8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primaryColor.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Total Production Qty:", style: TextStyle(fontWeight: FontWeight.w500)),
                        Text("${product.totalQuantity} Pcs", style: TextStyle(fontWeight: FontWeight.bold , color: onSurface)),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Total Cost:", style: TextStyle(fontWeight: FontWeight.w500)),
                        Text("৳ ${product.totalCost.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold , color: onSurface)),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Cost Per Piece:", style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor)),
                        Text("৳ ${product.costPerPis.toStringAsFixed(2)}", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: primaryColor)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Cost Breakdown Details",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: onSurface),
              ),
              const SizedBox(height: 10),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: product.costBreakdown.length,
                itemBuilder: (context, index) {
                  final item = product.costBreakdown[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(item.name, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: onSurface)),
                        Text("৳ ${item.amount.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: onSurface)),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
//globalSavedProducts
//label
//costPerPis: (map['costPerPis'] as num).toDouble(),