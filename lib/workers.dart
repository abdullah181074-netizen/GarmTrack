import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'notification.dart';


class Worker{

  final String id;
  final String name;
  final String sector;

  final String garmentsName;



  Worker({
    required this.id,
    required this.name,
    required this.sector,
    required this.garmentsName,
});

}




class AssignedOrder{

  final String batchNo;     //new add for production

  final String workerId;
  final String productName;
  final String quantity;
  final String size;
  final String price;
  final double totalPrice;
  final String deadline;
  final String descripton;

  final DateTime assignedDate;    //new add
  bool isCompleted;
  DateTime? completedDate;

  String? docId;



  AssignedOrder({
    required this.batchNo,

    required this.workerId,
    required this.productName,
    required this.quantity,
    required this.size,
    required this.price,
    required this.totalPrice,
    required this.deadline,
    required this.descripton,

    required this.assignedDate,

    this.isCompleted = false,
    this.completedDate,
});
  
  double get quantityDozen => double.tryParse(quantity) ?? 0;

  DateTime get deadlineDate => DateFormat('dd/MM/yyyy').parse(deadline);

  bool get isOverdue{
    final now = DateTime.now();
    final today = DateTime(now.year, now.month , now.day);
    return !isCompleted && deadlineDate.isBefore(today);
  }
}


class WorkerDatabase{

  static final List<Worker> registeredWorkers = [];


  static Future<String> generateNextBatchNo(String uid) async{
    final snap = await FirebaseFirestore.instance.collection('orders').where('ownerUid' , isEqualTo: uid).get();

    int maxNum = 0;

    for(final doc in snap.docs){
      final raw = (doc.data()['batchNo'] ?? '').toString();
      final match = RegExp(r'(\d+)$').firstMatch(raw);
      final n = match == null ? 0 : (int.tryParse(match.group(1)!) ?? 0);

      if(n > maxNum) maxNum = n;
    }

    return 'B-${(maxNum + 1).toString().padLeft(3, '0')}';
  }



  Future<String> generateNextWorkerId(String uid) async{
    final snap = await FirebaseFirestore.instance.collection('workers').where('ownerUid' , isEqualTo: uid).get();

    int maxNum = 0;

    final regex = RegExp(r'^w(\d+)$' , caseSensitive: false);

    for(final doc in snap.docs){
      final rawId = (doc.data()['workerId'] ?? doc.data()['id'] ?? '').toString().trim();

      final match = regex.firstMatch(rawId);

      if(match !=null ){
        final num = int.tryParse(match.group(1)!) ?? 0;

        if(num> maxNum) maxNum = num;
      }
    }

    final nextNum = maxNum+1;
    return 'W${nextNum.toString().padLeft(3, '0')}';
  }



  Future<void> addWorkerToFirestore({
    required String workerId,
    required String name,
    required String sector,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if(user == null) return;


    final cleanName = name.trim();
    if(user == null) return;

    await FirebaseFirestore.instance.collection('workers').add({
      'workerId' : workerId.trim(),
      'name' : name.trim(),
      'sector' : sector,
      'ownerUid' : user.uid,
      'createdAt' : FieldValue.serverTimestamp(),
    });
  }


  static void removeWorker(String workerId){
    registeredWorkers.removeWhere((w) => w.id == workerId);
    changes.value++;
  }



  //all assigned orders will be stored

  static final List<AssignedOrder> assignedOrders = [];

  //new add
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static int batchCounter = 0;

  static String nextBatchNo(){
    batchCounter++;
    return 'B-${batchCounter.toString().padLeft(3, '0')}';
  }



  static void addWorker(Worker worker){
    registeredWorkers.add(worker);

    changes.value++;  //new add
  }


  static void addOrder(AssignedOrder order){
    assignedOrders.add(order);

    changes.value++;
  }


  static void setCompleted(AssignedOrder order , bool completed){
    order.isCompleted = completed;
    order.completedDate = completed ? DateTime.now() : null;
    changes.value++;
  }


  static Worker ? findWorker(String id){
    for(final w in registeredWorkers){
      if(w.id == id) return w;
    }
    return null;
  }

  static List<AssignedOrder> ordersForGarments(String garmentsName){
    final ids = registeredWorkers
        .where((w)=> w.garmentsName.trim().toLowerCase() == garmentsName.trim().toLowerCase())
        .map((w)=> w.id)
        .toSet();
    
    return assignedOrders.where((o)=> ids.contains(o.workerId)).toList();
  }

}




class WorkerScreen extends StatefulWidget{

  final String adminGarmentsName;

  const WorkerScreen({super.key , required this. adminGarmentsName});

  @override
  State<WorkerScreen> createState() => WorkerScreenState();
}


class WorkerScreenState extends State<WorkerScreen>{


  String searchQuery ="";



  static const List<String> workerSectors = [
    'Cutting Operator',
    'Sewing Operator',
    'Packaging Operator'
  ];


  void showAddWorkerDialog(BuildContext context) {
    final nameController = TextEditingController();
    String selectedSector = workerSectors.first;
    const primaryColor = Color(0xFF15966A);

    showDialog(
      context: context,
      builder: (ctx) {
        final bool isDark = Theme.of(ctx).brightness == Brightness.dark;
        final Color onSurface = Theme.of(ctx).colorScheme.onSurface;

        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF262626) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Add New Worker',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: onSurface,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    style: TextStyle(color: onSurface),
                    decoration: InputDecoration(
                      labelText: 'Worker Name',
                      hintText: 'e.g. Karim Uddin',
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E1E1E)
                          : Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedSector,
                    dropdownColor:
                    isDark ? const Color(0xFF262626) : Colors.white,
                    style: TextStyle(color: onSurface, fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'Sector / Role',
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E1E1E)
                          : Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: workerSectors.map((sector) {
                      return DropdownMenuItem<String>(
                        value: sector,
                        child: Text(sector),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedSector = val;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async{

                    final user = FirebaseAuth.instance.currentUser;
                    if(user == null) return;


                    final workerName = nameController.text.trim();

                    if(workerName.isEmpty){
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Pleases Enter Worker name'),
                        backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }

                    final nextId = await WorkerDatabase().generateNextWorkerId(user.uid);

                    await WorkerDatabase().addWorkerToFirestore(
                        workerId: nextId,
                        name: workerName,
                        sector: selectedSector,
                    );

                    if(!ctx.mounted) return;

                    Navigator.pop(ctx);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$workerName ($nextId) added!'),
                      backgroundColor: primaryColor,
                      ),
                    );
                  },
                  child: const Text(
                    'Add Worker',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void confirmRemoveWorker(DocumentSnapshot doc) {

    final data = doc.data() as Map<String, dynamic> ?? {};
    final workerName = data['name']?.toString() ?? 'Worker';
    final workerId = data['workerId']?.toString() ?? '';

    showDialog(
      context: context,
      builder: (ctx) {
        final bool isDark = Theme.of(ctx).brightness == Brightness.dark;
        final Color onSurface = Theme.of(ctx).colorScheme.onSurface;

        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF262626) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Remove Worker?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: onSurface,
            ),
          ),
          content: Text(
            'Are you sure you want to remove $workerName ($workerId)?',
            style: TextStyle(
              color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                await doc.reference.delete();

                if(!ctx.mounted) return;

                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$workerName removed.'),
                  backgroundColor: Colors.redAccent,
                  ),
                );
              },
              child: const Text(
                'Remove',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }



  @override

  Widget build(BuildContext context){

    /*List<Worker> filteredWorkers = WorkerDatabase.registeredWorkers
        .where((worker) =>
    worker.garmentsName.trim().toLowerCase() ==
        widget.adminGarmentsName.trim().toLowerCase())
        .where((worker) =>
    worker.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
        worker.sector.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();

     */


    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(

      backgroundColor: Theme.of(context).scaffoldBackgroundColor,


      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: FloatingActionButton.extended(
          onPressed: () => showAddWorkerDialog(context),
          backgroundColor: const Color(0xFF15966A),
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text(
            'Add Worker',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),

      body: Column(
        children: [
          Padding(
              padding: const EdgeInsets.all(16.0),

            child: TextField(
              onChanged: (value){
                setState(() {
                  searchQuery = value;
                });
              },

              decoration: InputDecoration(
                hintText: 'Search Worker',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,

                fillColor: isDark ? const Color(0xFF262626) : Colors.grey.shade200,

                focusColor: Theme.of(context).cardColor,

                hoverColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade300,

                contentPadding: const EdgeInsets.symmetric(vertical: 0),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),

            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('workers')
                  .where(
                'ownerUid',
                isEqualTo: FirebaseAuth.instance.currentUser?.uid,
              )
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allDocs = snapshot.data?.docs ?? [];
                final query = searchQuery.trim().toLowerCase();

                final docs = allDocs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>? ?? {};
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final sector = (data['sector'] ?? '').toString().toLowerCase();
                  final id = (data['workerId'] ?? '').toString().toLowerCase();
                  return query.isEmpty ||
                      name.contains(query) ||
                      sector.contains(query) ||
                      id.contains(query);
                }).toList();

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No Workers found for your Garments.',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    final workerName = data['name']?.toString() ?? 'Unnamed';
                    final workerId = data['workerId']?.toString() ?? '';
                    final sector = data['sector']?.toString() ?? '';

                    final workerObj = Worker(
                      id: workerId,
                      name: workerName,
                      sector: sector,
                      garmentsName: widget.adminGarmentsName,
                    );

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF262626) : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        title: Text(
                          workerName,
                          style: TextStyle(
                            color: onSurface,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'ID: $workerId • $sector',
                            style: TextStyle(
                              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            /*IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                                size: 20,
                              ),
                              tooltip: 'Remove Worker',
                              onPressed: () => confirmRemoveWorker(doc),
                            ),

                             */
                            const Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                              color: Colors.grey,
                            ),
                          ],
                        ),


                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AssignProductScreen(worker: workerObj),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}




class AssignProductScreen extends StatefulWidget{
  final Worker worker;

  const AssignProductScreen({super.key , required this.worker});


  @override
  State<AssignProductScreen> createState()=> AssignProductScreenState();
}




class AssignProductScreenState extends State<AssignProductScreen>{



  final _productNameController  = TextEditingController();
  final _quantityController = TextEditingController();

  final _priceController = TextEditingController();

  final _sizeController = TextEditingController();

  final _descriptionController = TextEditingController();

  final dateController = TextEditingController();

  bool _isSaving = false;




  @override
  void initState(){
    super.initState();

    dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());


  }


  Future<void> selectDate(BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,

      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        dateController.text = DateFormat('dd/MM/yyyy').format(pickedDate);
      });
    }
  }

  Future<void> saveOrder() async {

      if(_isSaving) return;

      void showError(String message){
        if(!mounted) return;

        ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(message) , backgroundColor: Colors.redAccent),
        );
      }

      if (_productNameController.text.trim().isEmpty ||
          _quantityController.text.trim().isEmpty ||
          _priceController.text.trim().isEmpty ||
          _sizeController.text.trim().isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Please Fill in Product Name, Quantity, Size and Price'),
              backgroundColor: Colors.redAccent,
            ),
          );
        return;
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        showError('Please log in first');
        return;
      }
      
      final double? quantity = double.tryParse(_quantityController.text.trim());
      final double? pricePerPis = double.tryParse(_priceController.text.trim());

      if(quantity == null || quantity <= 0 || pricePerPis == null || pricePerPis <= 0){
        showError('Quality and price must be greater than 0');
        return;
      }

      setState(()=> _isSaving = true);

      try{
      final double totalPrice = pricePerPis * 12 * quantity;
      final String productName = _productNameController.text.trim();
      final String size = _sizeController.text.trim();
      final String description = _descriptionController.text.trim().isEmpty
          ? 'N/A'
          : _descriptionController.text.trim();
      final String batchNo = await WorkerDatabase.generateNextBatchNo(user.uid);

      await FirebaseFirestore.instance.collection('orders').add({
        'batchNo': batchNo,
        'workerId': widget.worker.id,
        'workerName': widget.worker.name,
        'sector': widget.worker.sector,
        'garmentsName': widget.worker.garmentsName,
        'ownerUid': user.uid,
        'productName': productName,
        'quantityDozen': quantity,
        'size': size,
        'pricePerPiece': pricePerPis,
        'totalPrice': totalPrice,
        'deadline': dateController.text,
        'description': description,
        'isCompleted' : false,
        'completedDate' : null,
        'isArchived' : false,
        'assignedDate': FieldValue.serverTimestamp(),
      });

      //WorkerDatabase.changes.value++;

      NotificationDatabase.add(
          type: NotificationType.update,
          target: NotificationTarget.production,
          icon: Icons.assignment_turned_in_outlined,
          title: 'New Order Assigned ($batchNo)',
          message: '$productName (${_quantityController.text.trim()} Dozen) assigned to ${widget.worker.name}',
      );

      _productNameController.clear();
      _quantityController.clear();
      _sizeController.clear();
      _priceController.clear();
      _descriptionController.clear();

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Order Assigned to ${widget.worker.name} Successfully!'),
            backgroundColor: const Color(0xFF15966A),
          ),
        );
    } catch (e) {
        debugPrint('saveOrder Error: $e');
        showError('Could not save Order : $e');
      } finally {
        if(mounted) setState(()=> _isSaving = false);
      }
  }





  @override
  Widget build(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(

        backgroundColor: Theme.of(context).scaffoldBackgroundColor,

        appBar: AppBar(

          backgroundColor: Color(0xFF15966A),
          title:  Text(
              'Assign Product to : ${widget.worker.name}',

               style: const TextStyle(color: Colors.white , fontSize: 18),
          ),

          centerTitle: true,

          //leading: Icon(Icons.arrow_back_outlined ,color: Colors.white),
        ),


        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),

          child: Column(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  Text(
                    'Sector: ${widget.worker.sector} (${widget.worker.id})',
                    style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 15),
                  ),

                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context)=>
                          WorkerOrdersScreen(worker: widget.worker),
                        ),
                      );
                    },


                    child: Row(
                      children: const [
                        Icon(Icons.task, size: 18, color: Color(0xFF15966A)),

                        SizedBox(width: 4),

                        Text(
                          'View All Orders',
                          style: TextStyle(color: Color(0xFF15966A), fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        Icon(Icons.chevron_right , size: 18, color: Colors.grey),
                      ],
                    ),

                  ),

                ],
              ),


              const SizedBox(height: 30),

              buildTextField(
                  controller: _productNameController,
                  hint: 'Product Name',
                  maxLength : 20,
              ),

              const SizedBox(height: 16),

              buildTextField(
                  controller: _quantityController,
                  hint: 'Quantity (Dozen)',

                  keyboardType: TextInputType.number,

                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],

              ),


              const SizedBox(height: 16),

              buildTextField(
                  controller: _sizeController,
                  hint: 'Size',
              ),


              const SizedBox(height: 16),

              buildTextField(
                  controller: _priceController,
                  hint: 'Price (per Pis)',


                keyboardType: TextInputType.number,

                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],

              ),

              const SizedBox(height: 16),

              buildFormLabel('Delivery Deadline'),

              TextFormField(

                controller: dateController,

                readOnly: true,

                onTap: ()=> selectDate(context),

                decoration: InputDecoration(

                  filled: true,

                  fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade200,

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),

                  suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today , color: Colors.grey),
                      onPressed: ()=> selectDate(context),
                  ),
                ),
              ),



              const SizedBox(height: 16),

              buildFormLabel('Add Description (Optional)'),

              buildTextField(
                  controller: _descriptionController,
                  hint: 'Right Here',
              ),



              const SizedBox(height: 30),


              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : saveOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF15966A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),

                  child: _isSaving ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(color: Colors.white , strokeWidth: 2.5),
                  )
                      : const Text('Add', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),


              const SizedBox(height: 20),

            ],
          )
        )
    );
  }



  Widget buildTextField({
    required TextEditingController controller,
    required String hint,

    TextInputType? keyboardType,

    List<TextInputFormatter>? inputFormatters,

    int? maxLength,
  }){

    return ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context , value , child){

          final int currentLength = value.text.length;

          final bool isWarning = maxLength != null && currentLength >= maxLength - 5;

          final bool isOverlimit = maxLength != null && currentLength > maxLength;

          final bool isDark = Theme.of(context).brightness == Brightness.dark;


          return Column(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

            TextFormField(
            controller: controller,

            validator: (value){

              if(value == null || value.isEmpty){
                return 'Please Enter $hint';
              }

              return null;
            },

            decoration: InputDecoration(
              hintText: hint,

              filled:  true,

              fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade200,

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),


              //character counter
              counterText: maxLength != null? '${controller.text.length}/$maxLength':null,

            ),
          ),

            ],
          );
        }
    );

  }



  Widget buildFormLabel(String text) {

    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: onSurface)),
    );
  }

}




class WorkerOrdersScreen extends StatefulWidget{

  final Worker worker;

  const WorkerOrdersScreen({super.key , required this.worker});


  @override
  State<WorkerOrdersScreen> createState()=> WorkerOrdersScreenState();

}



class WorkerOrdersScreenState extends State<WorkerOrdersScreen>{


  List _orders = [];
  bool _isLoading = true;
 
  @override
  void initState(){
    super.initState();
    _loadOrders();
  }
  
  
  
  Future<void> _loadOrders() async{
    final uid = FirebaseAuth.instance.currentUser?.uid;

    debugPrint('Loading orders for uid=$uid , workerId = ${widget.worker.id}');
    
    if(uid == null){
      if(mounted) setState(()=> _isLoading = false);
      return;
    }

    try{
      final snapshot = await FirebaseFirestore.instance.collection('orders').where('ownerUid' , isEqualTo: uid).where('workerId' , isEqualTo: widget.worker.id).get();

      debugPrint('Found ${snapshot.docs.length} orders');

      if(!mounted) return;

      setState(() {
        _orders = snapshot.docs.map((doc) => doc.data()).toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading orders: $e');
      if(mounted) setState(()=> _isLoading = false);
    }

  }



  Future<void> handleSaveTap() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Please log in first.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        return;
      }

      await FirebaseFirestore.instance.collection('orders').add({
        // your order fields here
        'ownerUid': user.uid,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Saved successfully!'),
            backgroundColor: Color(0xFF15966A),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Save failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
    }
  }


  Future<void> calculateTotal() async {
    try {
      final DateTimeRange? range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        helpText: 'Select Date Range',
        saveText: 'Calculate',
      );

      if (range == null) return;

      final fmt = DateFormat('dd/MM/yyyy');
      final start = DateTime(range.start.year, range.start.month, range.start.day);
      final end = DateTime(
        range.end.year,
        range.end.month,
        range.end.day,
        23,
        59,
        59,
      );

      double total = 0;
      int matchedCount = 0;

      for (final order in _orders) {
        final deadlineText = (order['deadline'] ?? '').toString().trim();
        if (deadlineText.isEmpty) continue;

        DateTime? date;
        try {
          date = fmt.parseStrict(deadlineText);
        } catch (_) {
          date = null;
        }

        if (date == null) continue;

        if (!date.isBefore(start) && !date.isAfter(end)) {
          final rawTotal = order['totalPrice'];
          final orderTotal = rawTotal is num
              ? rawTotal.toDouble()
              : double.tryParse(rawTotal?.toString() ?? '0') ?? 0;
          total += orderTotal;
          matchedCount++;
        }
      }

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Total Calculation'),
          content: Text(
            '${fmt.format(range.start)} - ${fmt.format(range.end)}\n'
                'Orders matched: $matchedCount\n\n\n'
                'Total: ৳${total.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint('calculateTotal error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Could not calculate total: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
    }
  }


  Widget _buildOrderCard(
      Map<String, dynamic> order,
      bool isDark,
      Color onSurface,
      ) {
    final String productName = (order['productName'] ?? '').toString();
    final String size = (order['size'] ?? '').toString();
    final String qty =
    (order['quantityDozen'] ?? order['quantity'] ?? '').toString();
    final String deadline = (order['deadline'] ?? '').toString();
    final String desc =
    (order['description'] ?? order['descripton'] ?? 'N/A').toString();
    final double totalVal =
        double.tryParse(order['totalPrice']?.toString() ?? '0') ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  productName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$qty Dozen • ৳${totalVal.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF15966A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Size: $size',
            style: TextStyle(
              color: isDark ? Colors.blue.shade300 : Colors.blue,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Deadline: $deadline',
            style: TextStyle(
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              fontSize: 13,
            ),
          ),
          if (desc.isNotEmpty && desc != 'N/A') ...[
            const SizedBox(height: 6),
            Text(
              'Note: $desc',
              style: TextStyle(
                color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    //List<AssignedOrder> workerOrder = WorkerDatabase.assignedOrders.where((order) => order.workerId == widget.worker.id).toList();

    return Scaffold(

      backgroundColor: isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.grey.shade50,
      appBar: AppBar(

        title: Text('${widget.worker.name}\'s Orders'),

        backgroundColor: const Color(0xFF15966A),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),


      body: _isLoading ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
          ? const Center(
        child: Text('No orders assigned yet..' , style: TextStyle(color: Colors.grey, fontSize: 16)),
      )
      : RefreshIndicator(
          onRefresh: _loadOrders,
          child: ListView(
              padding: const EdgeInsets.all(16),
              children: _orders.map((order) => _buildOrderCard(order, isDark, onSurface)).toList(),
          ),
      ),

      bottomNavigationBar: _orders.isEmpty
          ? null
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Material(
            color: const Color(0xFF15966A),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: calculateTotal,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    const Icon(Icons.calculate_outlined, color: Colors.white, size: 32),
                    const SizedBox(width: 12),
                    Container(width: 1, height: 36, color: Colors.white38),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Calculate Total for All Orders',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
//AssignedOrder