import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'workers.dart';
import 'notification.dart';


const Color primaycolor = Color(0xFF15966A);
const Color pendingColor = Color(0xFFE53935);

enum ProductionFilter {all , pending , completed }

//new add
final ValueNotifier<List<AssignedOrder>> archivedProductionOrders =
ValueNotifier<List<AssignedOrder>>([]);

class Stats{
  double total = 0;
  double done = 0;
  int count = 0;
  int doneCount = 0;

  double get pending => total - done;
  int get pendingCount => count - doneCount;
  double get progess => total == 0? 0.0 : done / total;
}



class ProductionScreen extends StatefulWidget{

  final String adminGarmentsName;

  final dynamic initialFilter;
  final bool showBackButton;
  //final bool showAppBar;

  const ProductionScreen({
    super.key,
    required this.adminGarmentsName,
    this.initialFilter,
    this.showBackButton = false,
  });


  @override
  State<ProductionScreen> createState()=> ProductionScreenState();

}


class ProductionScreenState extends State<ProductionScreen>{

  final searchController = TextEditingController();
  String searchQuery = '';

  //new add
  bool selectionMode = false;
  final Set<String> selectedOrderKeys = {};
  late ProductionFilter filter;
  Color? get onSurface => null;
  bool _isLoading = true;

  StreamSubscription<QuerySnapshot<Map<String , dynamic>>>? ordersSub;
  StreamSubscription<QuerySnapshot<Map<String , dynamic>>>? workersSub;

  @override
  void initState(){
    super.initState();
    filter = widget.initialFilter ?? ProductionFilter.all;
    startListening();
  }


  @override
  void dispose(){
    ordersSub?.cancel();
    workersSub?.cancel();
    searchController.dispose();
    super.dispose();
  }

  String numText(dynamic v){
    final num n = v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);
    return n == n.roundToDouble() ? n.toInt().toString() : n.toString();
  }

  void startListening(){
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null){
      _isLoading = false;
      return;
    }


    workersSub = FirebaseFirestore.instance.collection('workers')
    .where('ownerUid' , isEqualTo: uid)
    .snapshots()
    .listen((snap){
      WorkerDatabase.registeredWorkers
          ..clear()
          ..addAll(snap.docs.map((doc){
            final d = doc.data();
            return Worker(
                id: (d['workerId'] ?? d['id'] ?? '').toString(),
                name: (d['name'] ?? '').toString(),
                sector: (d['sector'] ?? '').toString(),
                garmentsName: widget.adminGarmentsName,
            );
          }));
      WorkerDatabase.changes.value++;
    },
      onError: (Object e) => debugPrint('workers listener error : $e'));


     ordersSub = FirebaseFirestore.instance.collection('orders').where('ownerUid' , isEqualTo: uid).snapshots().listen((snap){
       final active = <AssignedOrder>[];
       final archived = <AssignedOrder>[];

       for(final doc in snap.docs){
         final d = doc.data();
         final total = d['totalPrice'] ?? 0;

         final order = AssignedOrder(
             batchNo: (d['batchNo'] ?? '').toString(),
             workerId: (d['workerId'] ?? '').toString(),
             productName: (d['productName'] ?? '').toString(),
             quantity: numText(d['quantityDozen'] ?? d['quantity']),
             size: (d['size'] ?? '').toString(),
             price: numText(d['pricePerPiece'] ?? d['price']),
             totalPrice: total is num ? total.toDouble() : double.tryParse(total.toString()) ?? 0,
             deadline: (d['deadline'] ?? '').toString(),
             descripton: (d['description'] ?? 'N/A').toString(),
             assignedDate: d['assignedDate'] is Timestamp
                 ? (d['assignedDate'] as Timestamp).toDate()
                 : DateTime.now(),
         );

         order.docId = doc.id;
         order.isCompleted = d['isCompleted'] == true;

         if(d['completedDate'] is Timestamp){
           order.completedDate = (d['completedDate'] as Timestamp).toDate();
         }
         
         
         if(d['isArchived'] == true){
           archived.add(order);
         }
         else{
           active.add(order);
         }
       }
       
       WorkerDatabase.assignedOrders
       ..clear()
       ..addAll(active);
       archivedProductionOrders.value = archived;
       
       WorkerDatabase.changes.value++;
       
       if(mounted && _isLoading) setState(()=> _isLoading = false);
     },
       onError: (Object e){
       debugPrint('orders listener error: $e');
       
       if(mounted) setState(()=> _isLoading = false);
       }
     );
  }
  
  
  
  Future<void> updateOrderInFireStore(
      AssignedOrder order,
      Map<String , dynamic> fields,
      ) async {
    
    try{
      final id = order.docId;
      
      if(id == null) return;
      
      await FirebaseFirestore.instance.collection('orders').doc(id).update(fields);
    } catch (e) {
      debugPrint('update order failed: $e');

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('could not save to Firebase: $e'),
        backgroundColor: Colors.redAccent,
        ),
      );
    }
  }



  String orderKey(AssignedOrder o) =>
      '${o.batchNo}_${o.workerId}_${o.assignedDate.microsecondsSinceEpoch}';


  String fmt(double value){
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  Stats calStats(List<AssignedOrder> base){    //new thing to learn

    final s = Stats();

    for(final o in base){
      s.count++;
      s.total += o.quantityDozen;

      if(o.isCompleted){
        s.doneCount++;
        s.done += o.quantityDozen;
      }
    }

    return s;
  }


  List<AssignedOrder> activeOrdersForGarments(List<AssignedOrder> allOrders) {
    final archivedKeys = archivedProductionOrders.value.map(orderKey).toSet();
    return allOrders.where((o) => !archivedKeys.contains(orderKey(o))).toList();
  }


  List <AssignedOrder> applyFilters(List<AssignedOrder> base){
    final q = searchQuery.trim().toLowerCase();


    final list = base.where((o){
      if(filter == ProductionFilter.pending && o.isCompleted) return false;
      if(filter == ProductionFilter.completed && !o.isCompleted) return false;

      if(q.isEmpty) return true;

      final worker = WorkerDatabase.findWorker(o.workerId);

      final text = [
        o.productName,
        o.batchNo,
        o.size,
        o.workerId,
        worker?.name ?? '',
      ].join(' ').toLowerCase();

      return text.contains(q);
    }).toList();



    //nearest deadline on Top
    list.sort((a,b){

      if(a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;

      if(!a.isCompleted) return a.deadlineDate.compareTo(b.deadlineDate);

      return (b.completedDate ?? b.assignedDate)
          .compareTo(a.completedDate ?? a.assignedDate);
    });

    return list;
  }



  //new add
  void toggleSelection(AssignedOrder order) {
    final key = orderKey(order);
    setState(() {
      selectionMode = true;
      if (selectedOrderKeys.contains(key)) {
        selectedOrderKeys.remove(key);
        if (selectedOrderKeys.isEmpty) {
          selectionMode = false;
        }
      } else {
        selectedOrderKeys.add(key);
      }
    });
  }


  //new add
  void clearSelection() {
    setState(() {
      selectionMode = false;
      selectedOrderKeys.clear();
    });
  }


  //new add
  void moveSelectedToArchive(List<AssignedOrder> activeBase) {
    final toMove =
    activeBase.where((o) => selectedOrderKeys.contains(orderKey(o))).toList();

    if (toMove.isEmpty) return;

    archivedProductionOrders.value = [
      ...toMove,
      ...archivedProductionOrders.value,
    ];


    for(final order in toMove){
      updateOrderInFireStore(order, {'isArchived' : true});
    }

    final movedCount = toMove.length;
    clearSelection();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '$movedCount order(s) moved to Archive & excluded from progress',
          ),
          backgroundColor: primaycolor,
          action: SnackBarAction(
            label: 'VIEW',
            textColor: Colors.white,
            onPressed: openArchivedPage,
          ),
        ),
      );
  }


  //new add
  void openArchivedPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ArchivedOrdersScreen(
          orderKeyBuilder: orderKey,
          fmt: fmt,
        ),
      ),
    );
  }


  Future<void> syncInventoryItem(AssignedOrder order, bool completed) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final productKey =
        '${order.productName.trim().toLowerCase()}_${order.size.trim()}';

    final docRef = FirebaseFirestore.instance
        .collection('inventory')
        .doc('${uid}_$productKey');

    final String? firestoreorderId = order.docId;

    if(firestoreorderId == null || firestoreorderId.isEmpty){
      throw Exception('Order document ID is missing. Can not sync inventory');
    }

    final String orderId = firestoreorderId;

    final quantity = order.quantityDozen.toDouble();

    await FirebaseFirestore.instance.runTransaction((transaction) async{

      final snapshot = await transaction.get(docRef);
      final data = snapshot.data() ?? {};

      final processedOrders = List<String>.from(data['processedOrderIds'] ?? []);

      double store = (data['store'] as num?)?.toDouble() ?? 0;
      double godown = (data['godown'] as num?)?.toDouble() ?? 0;
      double factory = (data['factory'] as num?)?.toDouble() ?? 0;

      if(completed){
        if(processedOrders.contains(orderId)) return;

        factory += quantity;
        processedOrders.add(orderId);
      } else {
        if(!processedOrders.contains(orderId)) return;

        if(factory < quantity){
          throw Exception('Factory stock is insufficient to undo this completed order.');
        }

        factory -= quantity;
        processedOrders.remove(orderId);
      }


      transaction.set(
          docRef,
          {
            'ownerUid' : uid,
            'productName' : order.productName.trim(),
            'size' : order.size.trim(),
            'sector' : 'Factory',
            'store' : store,
            'godown' : godown,
            'factory' : factory,
            'total' : store + godown + factory,
            'processedOrderIds' : processedOrders,
            'lastBatchNo' : order.batchNo,
            'updatedAt' : FieldValue.serverTimestamp(),
          },

          SetOptions(merge: true),
      );
    });


  }



  Future<void> applyStatus(AssignedOrder order , bool completed) async {

    await updateOrderInFireStore(order, {
      'isCompleted' : completed,
      'completedDate' : completed ? Timestamp.now() : null,
    });

    WorkerDatabase.setCompleted(order, completed);
  }

  Future<void> setCompleted(AssignedOrder order, bool completed) async {

    try{

      await syncInventoryItem(order, completed);
      await applyStatus(order, completed);

      NotificationDatabase.add(
        type: completed ? NotificationType.update : NotificationType.reminder,
        target: NotificationTarget.production,
        icon: completed ? Icons.check_circle_outline : Icons.schedule,
        title: completed
            ? '${order.batchNo} Completed'
            : '${order.batchNo} Back to Pending',
        message: '${order.productName} (${order.quantity} Dozen) status Updated.',
      );

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              completed
                  ? '${order.batchNo} marked as completed'
                  : '${order.batchNo} moved back to pending',
            ),
            backgroundColor: completed ? primaycolor : Colors.grey.shade800,
            action: SnackBarAction(
              label: 'UNDO',
              textColor: Colors.white,
              onPressed: () => setCompleted(order, !completed),
            ),
          ),
        );
    } catch (e){
      debugPrint('Production/Inventory sync error: $e');

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update order: $e'),
        backgroundColor: Colors.redAccent,
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surfacebg = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(

      backgroundColor: surfacebg,


      appBar: widget.showBackButton
        ? AppBar(
        backgroundColor: primaycolor,
        foregroundColor: Colors.white,
        elevation: 0,

        title: const Text(
          'Production',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        centerTitle: true,

        leading: IconButton(
            onPressed: ()=> Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
        ),
      )
      : null,

      body: ValueListenableBuilder<int>(
          valueListenable: WorkerDatabase.changes,
          builder: (context , _ , __) {

          return ValueListenableBuilder<List<AssignedOrder>>(
              valueListenable: archivedProductionOrders,
              builder: (context, archivedList , ___) {


                if(_isLoading){
                  return const Center(child: CircularProgressIndicator(color: primaycolor));
                }

                final allGarmentsOrders = List<AssignedOrder>.from(WorkerDatabase.assignedOrders);

                final activeBase = activeOrdersForGarments(allGarmentsOrders);

                final Stats = calStats(activeBase);
                final visible = applyFilters(activeBase);

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            buildTopActionBar(activeBase, archivedList.length),
                            const SizedBox(height: 10),
                            buildSearchField(),
                            const SizedBox(height: 12),
                            buildProgressCard(Stats),
                            const SizedBox(height: 16),
                            buildFilterChips(Stats),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                    if (visible.isEmpty)
                      SliverToBoxAdapter(child: buildEmptyState(activeBase.isEmpty))
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                                (context, index) => buildOrderCard(visible[index]),
                            childCount: visible.length,
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                );
              }
            );
          },
      ),
    );
  }





  Widget buildTopActionBar(List<AssignedOrder> activeBase, int archivedCount) {

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    if (selectionMode) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: primaycolor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaycolor.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: clearSelection,
              icon: const Icon(Icons.close, size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${selectedOrderKeys.length} selected',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaycolor,
                  fontSize: 14,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: selectedOrderKeys.isEmpty
                  ? null
                  : () => moveSelectedToArchive(activeBase),
              icon: const Icon(Icons.archive_outlined, size: 16),
              label: const Text('Move to Page'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaycolor,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        OutlinedButton.icon(
          onPressed: activeBase.isEmpty
              ? null
              : () => setState(() => selectionMode = true),
          icon: const Icon(Icons.checklist, size: 17),
          label: const Text('Select Orders'),
          style: OutlinedButton.styleFrom(
            foregroundColor: onSurface,
            backgroundColor: Theme.of(context).cardColor,
            side: BorderSide(color: Colors.grey.shade300),
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: openArchivedPage,
          icon: const Icon(Icons.folder_copy_outlined, size: 17),
          label: Text('Moved ($archivedCount)'),
          style: OutlinedButton.styleFrom(
            foregroundColor: primaycolor,
            backgroundColor: Theme.of(context).cardColor,
            side: BorderSide(color: primaycolor.withOpacity(0.4)),
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }


  Widget buildProgressCard(Stats s){
    final percent = (s.progess * 100).round();

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment:CrossAxisAlignment.start,

        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              const Text(
                'Overall Progress',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              Text(
                '$percent%',
                style: const TextStyle(fontWeight: FontWeight.bold ,color: primaycolor),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: s.progess,
              minHeight: 8,
               backgroundColor: isDark? Colors.white12: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(primaycolor),
            ),
          ),

          const SizedBox(height: 8),
          Text(
            '${fmt(s.done)} of ${fmt(s.total)} dozen Completed',
            style: TextStyle(fontSize: 12, color: isDark? Colors.grey.shade400 : Colors.grey.shade600),
          ),
        ],
      ),
    );
  }


  Widget buildSearchField(){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return TextField(
      controller: searchController,
      onChanged: (value) => setState(()=> searchQuery = value),
      decoration: InputDecoration(
        hintText: 'Search Here',
        hintStyle: TextStyle(fontSize: 14, color: isDark? Colors.grey.shade400: Colors.grey.shade500),
        prefixIcon: const Icon(Icons.search ,color: Colors.grey),
        suffixIcon: searchQuery.isEmpty
          ? null
            : IconButton(
          icon: const Icon(Icons.close, color: Colors.grey),

          onPressed: (){
            searchController.clear();
            setState(()=> searchQuery = '');
          },
        ),

        filled: true,
        fillColor: Theme.of(context).cardColor,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }


  Widget buildFilterChips(Stats s){
    return Row(
      children: [
        filterChip('All' , s.count , ProductionFilter.all),
        const SizedBox(width: 8),

        filterChip('Pending' , s.pendingCount , ProductionFilter.pending),
        const SizedBox(width: 8),

        filterChip('Completed' , s.doneCount , ProductionFilter.completed),
      ],
    );
  }


  Widget filterChip(String label , int count , ProductionFilter value){
    final selected = filter == value;

    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return GestureDetector(
      onTap: ()=> setState(()=> filter = value),
      child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),

          decoration: BoxDecoration(
            color: selected ? primaycolor : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
          ),

        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : onSurface,
          ),
        ),
      ),
    );
  }

  Widget buildOrderCard(AssignedOrder order){
    final worker = WorkerDatabase.findWorker(order.workerId);
    final overdue = order.isOverdue;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    final isSelected = selectedOrderKeys.contains(orderKey(order));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: isSelected ? primaycolor : Theme.of(context).dividerColor,
          width: isSelected ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),

      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),

          onLongPress: ()=> toggleSelection(order),
          onTap: ()=> showDetails(order),
          child: Padding(
              padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Row(
                  children: [

                    if(selectionMode)...[
                      Checkbox(
                          value: isSelected,
                          activeColor: primaycolor,
                          visualDensity: VisualDensity.compact,
                          onChanged: (_)=> toggleSelection(order),
                      ),
                      const SizedBox(width: 4),
                    ],

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark? const Color(0xFF2A2A2A) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),

                      child: Text(
                        order.batchNo,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: isDark? Colors.grey.shade300 : Colors.grey.shade700,
                        ),
                      ),
                    ),

                    const Spacer(),
                    statusBadge(order.isCompleted),

                  ],
                ),


                const SizedBox(height: 10),

                Text(
                  order.productName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                  ),
                ),

                const SizedBox(height:4),

                Text(
                  'Size: ${order.size}',
                  style: TextStyle(fontSize: 13, color: isDark? Colors.blue.shade300 : Colors.blue.shade700),
                ),


                const SizedBox(height: 10),

                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    infoChip(Icons.person_outline, worker?.name ?? 'Unknown worker'),
                    infoChip(Icons.inventory_2_outlined, '${order.quantity} Dozen'),
                    infoChip(
                      Icons.calendar_today_outlined,
                      overdue ? 'Overdue · ${order.deadline}' : 'Due ${order.deadline}',
                      color: overdue ? pendingColor : null,
                    ),
                  ],
                ),


                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                        child: Text(
                          'Total ৳${order.totalPrice.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                    ),

                    if(!selectionMode) actionButton(order),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget statusBadge(bool done){
    final color = done? primaycolor : pendingColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10 , vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(done? Icons.check_circle : Icons.schedule , size : 14, color: color),
          const SizedBox(width: 4),
          Text(
            done ? 'Completed' : 'Pending',
            style: TextStyle(color: color , fontSize: 12 , fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }


  Widget infoChip(IconData icon , String text , {Color ? color}){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final c = color ?? (isDark ? Colors.grey.shade300 : Colors.grey.shade700);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),

        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5 , color: c),
          ),
        ),
      ],
    );
  }



  Widget actionButton(AssignedOrder order){

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    const padding = EdgeInsets.symmetric(horizontal: 12);

    if(order.isCompleted){
      return OutlinedButton.icon(
          onPressed: ()=> setCompleted(order, false),
          icon: const Icon(Icons.undo , size : 16),
          label: const Text('Mark Pending'),
          style: OutlinedButton.styleFrom(
            foregroundColor: pendingColor,
            side: BorderSide(color: pendingColor.withOpacity(0.5)),
            minimumSize: const Size(0,36),
            padding: padding,
            shape: shape,
          ),
      );
    }


    return ElevatedButton.icon(
      onPressed: ()=> setCompleted(order, true),
      icon: const Icon(Icons.check, size: 16),
      label: const Text('Mark Completed'),
      style: ElevatedButton.styleFrom(
        backgroundColor: primaycolor,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 36),
        padding: padding,
        shape: shape,
      ),
    );
  }



  void showDetails(AssignedOrder order){
    final worker = WorkerDatabase.findWorker(order.workerId);
    final dateTimeFormat = DateFormat('dd/MM/yyyy, hh:mm a');
    final markDone = !order.isCompleted;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    showModalBottomSheet(
      context : context,
      isScrollControlled : true,
      backgroundColor: Theme.of(context).cardColor,
      shape : const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),

      builder: (sheetContext)=> SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark? Colors.grey.shade700 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Text(
                      order.batchNo,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: isDark? Colors.grey.shade400 : Colors.grey.shade600,
                      ),
                    ),

                    const Spacer(),
                    statusBadge(order.isCompleted),
                  ],
                ),

                const SizedBox(height: 10),

                Text(
                  order.productName,
                  style: const TextStyle(fontWeight: FontWeight.bold , fontSize: 20),
                ),


                const SizedBox(height: 14),

                detailRow('Woker' , worker?.name ?? 'Unknown'),
                detailRow('Worker ID', order.workerId),
                detailRow('Sector', worker?.sector ?? '-'),
                detailRow('Quantity', '${order.quantity} Dozen'),
                detailRow('Size', order.size),
                detailRow('Price (per piece)', '৳${order.price}'),
                detailRow('Total price', '৳${order.totalPrice.toStringAsFixed(0)}'),
                detailRow('Assigned on', dateTimeFormat.format(order.assignedDate)),
                detailRow(
                  'Deadline',
                  order.deadline,
                  valueColor: order.isOverdue ? pendingColor : null,
                ),

                if(order.completedDate !=null)
                  detailRow('Completed on' , dateTimeFormat.format(order.completedDate!)),

                if(order.descripton != 'N/A') detailRow('Note' , order.descripton),


                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 50,

                  child: ElevatedButton.icon(
                    onPressed: (){
                      Navigator.pop(sheetContext);
                      setCompleted(order, markDone);
                    },

                    icon: Icon(markDone ? Icons.check : Icons.undo , size: 18),
                    label: Text(markDone ? 'Mark as Completed' : 'Mark as Pending'),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: markDone ? primaycolor  : pendingColor,
                      foregroundColor: Colors.white,

                      elevation: 0,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ),
    );
  }




  Widget detailRow(String label , String value, {Color? valueColor}){

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          SizedBox(
            width: 130,

            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ),

          Expanded(
              child: Text(
                value,
                style: TextStyle(
                  color: valueColor ?? onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ),
        ],
      ),
    );
  }





  Widget buildEmptyState(bool noOrdersAtAll){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48 , horizontal: 32),

      child: Column(
        children: [
          Icon(
            noOrdersAtAll ? Icons.inventory_2_outlined :  Icons.search_off,
            size: 56,
            color: isDark? Colors.grey.shade600 : Colors.grey.shade400,
          ),

          const SizedBox(height: 12),

          Text(
            noOrdersAtAll
                  ? 'Assign a product to a worker and it will appear here'
                  : 'Try a different Search or filter.',

            textAlign: TextAlign.center,
            style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600 , fontSize: 13),
          ),
        ],
      ),
    );
  }
}




class ArchivedOrdersScreen extends StatelessWidget {
  final String Function(AssignedOrder) orderKeyBuilder;
  final String Function(double) fmt;

  const ArchivedOrdersScreen({
    super.key,
    required this.orderKeyBuilder,
    required this.fmt,
  });

  Future<void> restoreOrder(BuildContext context , AssignedOrder order)async {
    final targetKey = orderKeyBuilder(order);

    archivedProductionOrders.value = archivedProductionOrders.value.where((o) => orderKeyBuilder(o) != targetKey).toList();

    final alreadyInActive = WorkerDatabase.assignedOrders.any((o) => orderKeyBuilder(o) == targetKey);


    if(!alreadyInActive){
      WorkerDatabase.assignedOrders.add(order);
      WorkerDatabase.changes.value++;
    }
    
    final id = order.docId;
    
    if(id != null){
      await FirebaseFirestore.instance.collection('orders').doc(id).update({'isArchived' : false});
    }

    if(!context.mounted) return;

    ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('${order.batchNo} restored to Production'),
      backgroundColor: primaycolor,
      ),
    );

  }

  @override
  Widget build(BuildContext context) {

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: primaycolor,
        foregroundColor: Colors.white,
        title: const Text('Archived Orders'),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<List<AssignedOrder>>(
        valueListenable: archivedProductionOrders,
        builder: (context, list, _) {
          if (list.isEmpty) {
            return Center(
              child: Text(
                'No orders moved here yet.',
                style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 14),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final order = list[index];
              final worker = WorkerDatabase.findWorker(order.workerId);

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          order.batchNo,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => restoreOrder(context ,order),
                          icon: const Icon(Icons.restore, size: 16),
                          label: const Text('Restore'),
                          style: TextButton.styleFrom(
                            foregroundColor: primaycolor,
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      order.productName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Worker: ${worker?.name ?? 'Unknown'} · ${fmt(order.quantityDozen)} Dozen · Size: ${order.size}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

//syncInventoryItem
//AssignedOrder
//startListening
//section