import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'workers.dart';
import 'notification.dart';

class InventoryItem{

  final String id;
  final String name;
  final String size;
  final String category;
  final String? imageUrl;

  int storeQty;
  int godownQty;
  int factoryQtyy;


  InventoryItem({
    required this.id,
    required this.name,
    required this.size,
    required this.category,
    required this.storeQty,
    required this.godownQty,
    required this.factoryQtyy,
    this.imageUrl,
});

  int get totalQty => storeQty + godownQty + factoryQtyy;
}


class StockCredit{
  final String itemId;
  final int dozens;
  StockCredit(this.itemId, this.dozens);
}



class InventoryDatabase{

  static final List<InventoryItem> items = [];

  static final Map<String , StockCredit> credits = {};


  static InventoryItem ? find(String name , String size){
    final n = name.trim().toLowerCase();
    final s = size.trim().toLowerCase();


    for(final item in items){
      if(item.name.trim().toLowerCase() == n && item.size.trim().toLowerCase() == s){
        return item;
      }
    }

    return null;
  }


  static void addFactoryStock({
    required String batchNo,
    required String name,
    required String size,
    required int dozens,
}){

    if(dozens <= 0)
      return;

    //if already added , never added twice
    if(credits.containsKey(batchNo))
      return;

    InventoryItem? item = find(name , size);

    if(item == null){
      item = InventoryItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: name.trim(),
          size: size.trim().isEmpty? 'N/A' : size.trim(),
          category: 'Production',
          storeQty: 0,
          godownQty: 0,
          factoryQtyy: 0
      );
      items.add(item);
    }


    item.factoryQtyy += dozens;
    credits[batchNo] = StockCredit(item.id, dozens);
  }



  static String? removeFactoryStock(String batchNo){
    final credit = credits.remove(batchNo);

    if(credit == null)
      return null;


    InventoryItem? item;
    for(final i in items){
      if(i.id == credit.itemId){
        item = i;
        break;
      }
    }

    if(item == null) return null;

    int left = credit.dozens;

    final fromFactory = left < item.factoryQtyy ? left: item.factoryQtyy;
    item.factoryQtyy -= fromFactory;
    left -= fromFactory;


    final fromGodown = left < item.godownQty ? left : item.godownQty;
    item.godownQty -= fromGodown;
    left -= fromGodown;

    final fromStrore = left < item.storeQty ? left : item.storeQty;
    item.storeQty -= fromStrore;


    if(item.totalQty == 0 && item.category == 'Production'){
      items.remove(item);
    }

    return null;
  }


  static void syncWithProduction(){
    final completed = WorkerDatabase.assignedOrders.where((o) => o.isCompleted).toList();

    final completedBatches = completed.map((o)=> o.batchNo).toSet();

    for(final batchNo in credits.keys.toList()){
      if(!completedBatches.contains(batchNo)){
        removeFactoryStock(batchNo);
      }
    }


    for(final o in completed){
      addFactoryStock(
          batchNo: o.batchNo,
          name: o.productName,
          size: o.size,
          dozens: o.quantityDozen.round(),
      );
    }
  }
}



class InventoryScreen extends StatefulWidget{

  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState()=> InventoryScreenState();
}

class InventoryScreenState extends State<InventoryScreen>{

  String selectedSedtion = 'All';
  String searchQuery = '';

  List<InventoryItem> get inventoryList => InventoryDatabase.items;

  List inventoryItems = [];
  bool isLoading = true;


  @override
  void initState(){
    super.initState();
    //WorkerDatabase.changes.addListener(onProductionChanged);
    loadInventory();
  }

  Future<void> loadInventory() async{
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null) {
      if(mounted) setState(()=> isLoading = false);
      return;
    }

    if(mounted) setState(()=> isLoading = true);

    try{
      final snap = await FirebaseFirestore.instance
          .collection('inventory')
          .where('ownerUid' , isEqualTo: uid).get();

      final rows = snap.docs.map((doc){
        final data = Map<String , dynamic>.from(doc.data());

        data['docId'] = doc.id;
        return data;
      }).toList();


      if(mounted){
        setState((){
          inventoryItems = rows;
          isLoading = false;
        });
      }
    } catch (e){
      debugPrint('Failed to load inventory: $e');

      if(mounted) setState(()=> isLoading = false);
    }
  }




  Future<void> saveOrderToInventoryFirestore(AssignedOrder order) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final productKey =
        '${order.productName.trim().toLowerCase()}_${order.size.trim()}';
    final docRef = FirebaseFirestore.instance
        .collection('inventory')
        .doc('${uid}_$productKey');

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data() ?? {};

      final currentStore = (data['store'] as num?)?.toDouble() ?? 0;
      final currentGodown = (data['godown'] as num?)?.toDouble() ?? 0;
      final currentFactory = (data['factory'] as num?)?.toDouble() ?? 0;

      final addedQty = order.quantityDozen;
      final nextFactory = currentFactory + addedQty;
      final nextTotal = currentStore + currentGodown + nextFactory;

      tx.set(docRef, {
        'ownerUid': uid,
        'productName': order.productName.trim(),
        'size': order.size.trim(),
        'sector': 'Factory',
        'store': currentStore,
        'godown': currentGodown,
        'factory': nextFactory,
        'total': nextTotal,
        'lastBatchNo': order.batchNo,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }


  void onProductionChanged(){
    if(mounted) setState(() {});
  }


  @override
  void dispose(){
    WorkerDatabase.changes.removeListener(onProductionChanged);
    super.dispose();
  }


  List<InventoryItem> get FilteredItems{
    return inventoryList.where((item){
      final matchesSearch = item.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
        item.size.toLowerCase().contains(searchQuery.toLowerCase());


      if(!matchesSearch)
        return false;


      if(selectedSedtion == 'Store') return item.storeQty > 0;
      if(selectedSedtion == 'Godown') return item.godownQty > 0;
      if(selectedSedtion == 'Factory') return item.factoryQtyy > 0;

      return true;

    }).toList();
  }


  void addNewProduct(String name, String size, String category , int store , int godown , int factory, String? imageUrl){
    setState(() {
      inventoryList.add(
        InventoryItem(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: name,
            size: size.isEmpty ? 'N/A' :size,
            category: category,

            storeQty: store,
            godownQty: godown,
            factoryQtyy: factory,
            imageUrl: imageUrl,
        ),
      );
    });
  }


  Future<bool> transferStock(Map<String , dynamic> item , String fromLocation , String toLocation , int amount) async{

    if(amount <= 0 || fromLocation == toLocation) {
      return false;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null) return false;

    final docId = item['docId']?.toString();

    if(docId == null || docId.isEmpty){
      debugPrint('Inventory document Id not found');
      return false;
    }

    final docRef = FirebaseFirestore.instance.collection('inventory').doc(docId);


    try{

      await FirebaseFirestore.instance.runTransaction((transaction) async{

        final snapshot = await transaction.get(docRef);

        if(!snapshot.exists){
          throw Exception('Inventory item not found');
        }

        final data = snapshot.data()!;

        if(data['ownerUid'] != uid){
          throw Exception('You cannot update another user inventory');
        }


        double store = (data['store'] as num?)?.toDouble() ?? 0;
        double godown = (data['godown'] as num?)?.toDouble() ?? 0;
        double factory = (data['factory'] as num?)?.toDouble() ?? 0;

        double sourceQty = 0;

        if (fromLocation == 'Store') sourceQty = store;
        if (fromLocation == 'Godown') sourceQty = godown;
        if (fromLocation == 'Factory') sourceQty = factory;

        if (sourceQty < amount) {
          throw Exception(
            'Insufficient stock! Available: ${sourceQty.toStringAsFixed(0)}',
          );
        }

        // Deduct from source
        if (fromLocation == 'Store') store -= amount;
        if (fromLocation == 'Godown') godown -= amount;
        if (fromLocation == 'Factory') factory -= amount;


        // Add to destination
        if (toLocation == 'Store') store += amount;
        if (toLocation == 'Godown') godown += amount;
        if (toLocation == 'Factory') factory += amount;

        // Calculate total stock
        final total = store + godown + factory;

        // Save all quantities in Firestore
        transaction.update(docRef, {
          'store': store,
          'godown': godown,
          'factory': factory,
          'total': total,
          'updatedAt': FieldValue.serverTimestamp(),
        });

      });

      await loadInventory();

      await NotificationDatabase.add(
        type: NotificationType.update,
        target: NotificationTarget.inventory,
        icon: Icons.swap_horiz,
        title: 'Stock Transferred ($fromLocation → $toLocation)',
        message:
        '$amount Dozen moved from $fromLocation to $toLocation',
      );


      if(mounted){
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$amount Dozen successfully moved to $toLocation!'),
          backgroundColor: const Color(0x15966A),
          ),
        );
      }

      return true;
    } catch (e){
      debugPrint('Stock transfer error : $e');

      if(mounted){
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Transfer Failed: $e'),
          backgroundColor: Colors.redAccent,
          ),
        );
      }

      return false;
    }


  }




  @override
  Widget build(BuildContext context){

    const primaryColor = Color(0xFF15966A);

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color onSurface = Theme.of(context).colorScheme.onSurface;



    final query = searchQuery.trim().toLowerCase();


    final filteredItems = inventoryItems.where((item) {
      final name = (item['productName'] ?? '').toString().toLowerCase();
      final size = (item['size'] ?? '').toString().toLowerCase();

      final store = (item['store'] as num?)?.toDouble() ?? 0;
      final godown = (item['godown'] as num?)?.toDouble() ?? 0;
      final factory = (item['factory'] as num?)?.toDouble() ?? 0;

      final matchesSearch =
          name.contains(query) || size.contains(query);

      if (!matchesSearch) return false;

      if (selectedSedtion == 'Store') return store > 0;
      if (selectedSedtion == 'Godown') return godown > 0;
      if (selectedSedtion == 'Factory') return factory > 0;

      return true;
    }).toList();

    //pull tha lasest completed / pending orders
    //InventoryDatabase.syncWithProduction();

    //loadInventory();

    return Scaffold(

      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 20),

          child: FloatingActionButton.extended(
            onPressed: ()=> showAddProductDialog(context),    //not add yet
            backgroundColor: primaryColor,
            elevation: 3,
            icon: const Icon(Icons.add, color: Colors.white, size: 20),
            label: const Text(
              "Add Product",
              style: TextStyle(color: Colors.white , fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
      ),


      body: SafeArea(
          child: Column(
            children: [

              //Search and section filter bar

              Container(
                color: Theme.of(context).cardColor,
                padding: const EdgeInsets.all(16.0),

                child: Column(
                  children: [
                    TextField(
                      onChanged: (val) => setState(()=> searchQuery = val),

                      decoration: InputDecoration(
                        hintText: "Search name or size...",
                        hintStyle: TextStyle(color: isDark? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 14),

                        prefixIcon: Icon(Icons.search, color: isDark? Colors.grey.shade400 : Colors.grey.shade600),

                        filled: true,
                        fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100,

                        contentPadding: const EdgeInsets.symmetric(vertical: 0),

                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),

                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: primaryColor ,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),



                    const SizedBox(height: 12),


                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [

                        buildTabButton("All", primaryColor),
                        buildTabButton("Store", primaryColor),
                        buildTabButton("Godown", primaryColor),
                        buildTabButton("Factory", primaryColor),

                      ],
                    ),
                  ],
                ),
              ),


              const Divider(height: 1, color: Colors.black12),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: loadInventory,
                   child: isLoading
                       ? const Center(child: CircularProgressIndicator())
                       : filteredItems.isEmpty
                       ? ListView(
                           children: [
                            const SizedBox(height: 120),
                            Center(
                              child: Text(
                                "No items found for $selectedSedtion",
                                 style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ),
                          ],
                   )
                   : ListView.builder(
                     padding: const EdgeInsets.only(
                       left: 16,
                       right: 16,
                       top: 16,
                       bottom: 80,
                     ),
                     itemCount: filteredItems.length,
                     itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return buildInventoryCard(item, primaryColor);
                    },
                  ),
                ),
              ),
            ],
          ),
      )

    );
  }


  Widget buildTabButton(String label , Color primaryColor){

    final isSelected = selectedSedtion == label;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Expanded(
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3.0),

            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isSelected ? primaryColor : (isDark ? const Color(0xFF2A2A2A): Colors.grey.shade100),
                foregroundColor: isSelected ? Colors.white : onSurface,
                elevation: 0,

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),

              onPressed: ()=> setState(()=> selectedSedtion = label),

              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
        ),
    );
  }


  Widget buildInventoryCard(Map<String, dynamic> item, Color primaryColor) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    final String name = (item['productName'] ?? item['name'] ?? '').toString();
    final String size = (item['size'] ?? '').toString();
    final String? imageUrl = item['imageUrl'] as String?;

    final int storeQty = ((item['store'] ?? item['storeQty'] ?? 0) as num).toInt();
    final int godownQty = ((item['godown'] ?? item['godownQty'] ?? 0) as num).toInt();
    final int factoryQty = ((item['factory'] ?? item['factoryQtyy'] ?? 0) as num).toInt();
    final int totalQty = ((item['total'] ?? item['totalQty'] ?? (storeQty + godownQty + factoryQty)) as num).toInt();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: imageUrl != null && imageUrl.isNotEmpty
                ? (imageUrl.startsWith('http')
                ? Image.network(
              imageUrl,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  buildImagePlaceholder(context),
            )
                : Image.file(
              File(imageUrl),
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  buildImagePlaceholder(context),
            ))
                : buildImagePlaceholder(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDark ? Colors.grey.shade50 : Colors.black87,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2c2c2c) : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "Size: $size",
                            style: TextStyle(
                              color: onSurface,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (selectedSedtion == 'All')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? primaryColor : const Color(0xFFDDF5E8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "Total: $totalQty",
                          style: TextStyle(
                            color: isDark ? Colors.white : primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (selectedSedtion == 'All') ...[
                  Row(
                    children: [
                      buildStockBadge(
                        "Store",
                        storeQty,
                        isDark ? Colors.white : primaryColor,
                        isDark ? Colors.grey.shade800 : const Color(0xFFDDF5E8),
                      ),
                      const SizedBox(width: 8),
                      buildStockBadge(
                        "Godown",
                        godownQty,
                        isDark ? Colors.white : primaryColor,
                        isDark ? Colors.grey.shade800 : const Color(0xFFDDF5E8),
                      ),
                      const SizedBox(width: 8),
                      buildStockBadge(
                        "Factory",
                        factoryQty,
                        isDark ? Colors.white : primaryColor,
                        isDark ? Colors.grey.shade800 : const Color(0xFFDDF5E8),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            selectedSedtion == 'Store'
                                ? Icons.store
                                : selectedSedtion == 'Godown'
                                ? Icons.warehouse
                                : Icons.factory,
                            color: primaryColor,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "In $selectedSedtion: ",
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          Text(
                            "${selectedSedtion == 'Store' ? storeQty : selectedSedtion == 'Godown' ? godownQty : factoryQty} pcs",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.grey.shade100 : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          side: BorderSide(color: primaryColor.withOpacity(0.4)),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        onPressed: () => showTransferBottomSheet(
                          context,
                          item,
                          primaryColor,
                          initialFrom: selectedSedtion,
                        ),
                        icon: const Icon(Icons.swap_horiz, size: 14),
                        label: const Text(
                          "Move Stock",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget buildImagePlaceholder(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 50,
      height: 50,

      decoration: BoxDecoration(
        color: isDark? const  Color(0xFF2A2A2A) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: const Icon(Icons.image_outlined, color: Colors.grey, size: 24),
    );
  }



  Widget buildStockBadge(String label , int qty , Color textColor , Color bgColor){

    return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),

          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                "$qty",
                style: TextStyle(
                  fontSize: 12,
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
    );
  }




  void showTransferBottomSheet(
      BuildContext context,
      Map<String ,dynamic> item,
      Color primaryColor,{
        required String initialFrom,
  }){

    String fromLocation = initialFrom;
    String toLocation = initialFrom == 'Store' ? 'Godown' : 'Store';

    final String itemName = (item['productName'] ?? item['name'] ?? '').toString();
    final String itemSize = (item['size'] ?? '').toString();

    final TextEditingController amountController = TextEditingController();

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;


    showModalBottomSheet(
        context: context,

        isScrollControlled: true,
        backgroundColor: Theme.of(context).cardColor,

        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx){
          return StatefulBuilder(
              builder: (ctx, setModalState){
                return Padding(
                    padding: EdgeInsets.only(
                      top: 20,
                      left: 20,
                      right: 20,
                      bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                    ),

                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,

                        children: [
                          Text(
                            "Transfer Stock: ${itemName}",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: onSurface),
                          ),

                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8 , vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark? const Color(0xFF2C2C2C) : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(6),
                            ),

                            child: Text(
                              "Size: ${itemSize}",
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: onSurface),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [
                                  const Text(
                                      "From Location ",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),

                                  DropdownButton<String>(

                                      value: fromLocation,
                                      isExpanded: true,
                                      items: ['Store' , 'Godown' , 'Factory'].map((loc){
                                        return DropdownMenuItem(
                                          value: loc,
                                          child: Text(loc)
                                        );
                                      }).toList(),

                                      onChanged: (val){
                                        if(val != null) setModalState(()=> toLocation = val);
                                      },
                                  ),
                                ],
                              ),
                          ),

                          const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Icon(Icons.arrow_forward_rounded, color: Colors.grey),
                          ),

                          Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [
                                  const Text(
                                    "To Location",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),

                                  DropdownButton<String>(
                                      value: toLocation,
                                      isExpanded : true,
                                      items: ['Store' , 'Godown' , 'Factory'].map((loc){
                                        return DropdownMenuItem(value: loc ,child: Text(loc));
                                      }).toList(),
                                      onChanged: (val){
                                        if(val != null)
                                          setModalState (()=> toLocation = val);
                                      },
                                  ),
                                ],
                              ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: "Quantity to Transfer",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),


                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 48,

                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                            onPressed: () async{

                            if(fromLocation == toLocation){
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Source and Destination cannot be same!'),
                                ),
                              );

                              return;
                            }

                            final amount = int.tryParse(amountController.text) ?? 0;

                            if(amount <=0){
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Enter a valid quantity'),
                                ),
                              );

                              return;
                            }

                            final success = await transferStock(
                                item,
                                fromLocation,
                                toLocation,
                                amount,
                            );

                            if(success && ctx.mounted){
                              Navigator.pop(ctx);
                            }
                            },
                            child: const Text(
                              "Confirm Transfer",
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                        ),
                      ),
                    ],
                  ),
                );
              },
          );
        },
    );
  }

  //add new Product Dialog

  void showAddProductDialog(BuildContext context) {
    final nameController = TextEditingController();
    final sizeController = TextEditingController();

    final categoryController = TextEditingController(text: "General");

    final storeController = TextEditingController(text: "0");
    final godownController = TextEditingController(text: "0");
    final factoryController = TextEditingController(text: "0");


    String? selectedImagePath;

    showDialog(
      context: context,
      builder: (ctx) {

        return StatefulBuilder(
            builder: (context, setDialogState){

              final bool isDark = Theme.of(context).brightness == Brightness.dark;

              return AlertDialog(
                title: const Text("Add New Product"),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [

                      //Image Picker
                      GestureDetector(
                        onTap: () async{
                          final ImagePicker picker = ImagePicker();
                          final XFile? image = await picker.pickImage(source: ImageSource.gallery);   //camera theke o neya jabe

                          if(image != null){
                            setDialogState((){
                              selectedImagePath = image.path;
                            });
                          }
                        },

                        child: Container(
                          height: 70,

                          width: double.infinity,

                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),

                          child: selectedImagePath !=null
                            ?ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(selectedImagePath!),
                              fit: BoxFit.cover,
                            ),
                          )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Icons.add_a_photo_outlined, color: Color(0xFF15966A), size: 28),
                                    SizedBox(height: 4),
                                    Text(
                                      "Tap to upload product photo",
                                      style: TextStyle(fontSize: 12, color: Colors.grey),
                                    )
                                  ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: "Product Name"),
                      ),

                      TextField(
                        controller: sizeController,
                        decoration: const InputDecoration(labelText: "Size"),
                      ),


                      TextField(
                        controller: categoryController,
                        decoration: const InputDecoration(labelText: "Category"),
                      ),


                      TextField(
                        controller: storeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: "Store Initial Stock"),
                      ),

                      TextField(
                        controller: godownController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: "Godown Initial Stock"),
                      ),


                      TextField(
                        controller: factoryController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: "Factory Initial Stock"),
                      ),


                    ],
                  ),
                ),


                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel"),
                  ),


                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF15966A),
                    ),
                    onPressed: () {
                      if (nameController.text.isNotEmpty) {
                        addNewProduct(
                          nameController.text,
                          sizeController.text,
                          categoryController.text,

                          int.tryParse(storeController.text) ?? 0,
                          int.tryParse(godownController.text) ?? 0,
                          int.tryParse(factoryController.text) ?? 0,

                          selectedImagePath,
                        );
                        Navigator.pop(ctx);
                      }
                    },

                    child: const Text("Save", style: TextStyle(color: Colors.white)),
                  ),
                ],
              );
            }
        );

      },
    );
  }
}