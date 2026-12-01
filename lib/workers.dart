import 'dart:math';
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

  static final List<Worker> registeredWorkers = [

    Worker(
      id: 'W001',
      name: 'Rahim Ahmed',
      sector: 'Cutting Operator',
      garmentsName: 'Al Selim Garments', // Matches your dashboard admin garments name
    ),

  ];


  static String nextWorkerId(){
    
    int maxNum = 0;
    
    for(final w in registeredWorkers){
      final numPart = int.tryParse(w.id.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

      if(numPart > maxNum)
        maxNum = numPart;
    }

    return 'W${(maxNum + 1).toString().padLeft(3,'0')}';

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
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter Worker Name'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }

                    final newWorker = Worker(
                      id: WorkerDatabase.nextWorkerId(),
                      name: nameController.text.trim(),
                      sector: selectedSector,
                      garmentsName: widget.adminGarmentsName,
                    );

                    setState(() {
                      WorkerDatabase.addWorker(newWorker);
                    });

                    Navigator.pop(ctx);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                        Text('${newWorker.name} (${newWorker.id}) added!'),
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

  void confirmRemoveWorker(Worker worker) {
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
            'Are you sure you want to remove ${worker.name} (${worker.id})?',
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
              onPressed: () {
                setState(() {
                  WorkerDatabase.removeWorker(worker.id);
                });
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${worker.name} removed.'),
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

    List<Worker> filteredWorkers = WorkerDatabase.registeredWorkers
        .where((worker) =>
    worker.garmentsName.trim().toLowerCase() ==
        widget.adminGarmentsName.trim().toLowerCase())
        .where((worker) =>
    worker.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
        worker.sector.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();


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

            child: filteredWorkers.isEmpty? const Center(
              child: Text(
                'No Workers found for your Garments.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ):ListView.builder(

               padding: const EdgeInsets.symmetric(horizontal: 16),
               itemCount: filteredWorkers.length,
               itemBuilder: (context, index){
                 final worker = filteredWorkers[index];

                 return Container(
                   margin: const EdgeInsets.only(bottom: 12),

                   decoration: BoxDecoration(

                     color: isDark ? const Color(0xFF262626): Colors.grey.shade200,    //242

                     borderRadius: BorderRadius.circular(12),

                     boxShadow: [
                       BoxShadow(
                         color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                         blurRadius: 6,
                         offset: const Offset(0,2),
                       ),
                     ],
                   ),

                   child: ListTile(
                     contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),

                     title: Text(
                       worker.name,

                       style:  TextStyle(
                         color: onSurface,
                         fontWeight: FontWeight.bold,
                         fontSize: 16,
                       ),
                     ),

                     /*subtitle: Padding(
                         padding: const EdgeInsets.only(top: 4),

                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,

                           children: [
                             Text(
                               'ID: ${worker.id}',
                               style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 12),
                             ),
                           ],
                         ),
                     ),

                      */


                     subtitle: Padding(
                       padding: const EdgeInsets.only(top: 4),
                       child: Text(
                         'ID: ${worker.id} • ${worker.sector}',
                         style: TextStyle(
                           color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                           fontSize: 12,
                         ),
                       ),
                     ),



                     trailing: Row(
                       mainAxisSize: MainAxisSize.min,
                       children: [
                         IconButton(
                           icon: const Icon(
                             Icons.delete_outline,
                             color: Colors.redAccent,
                             size: 20,
                           ),
                           tooltip: 'Remove Worker',
                           onPressed: () => confirmRemoveWorker(worker),
                         ),
                         const Icon(
                           Icons.arrow_forward_ios,
                           size: 16,
                           color: Colors.grey,
                         ),
                       ],
                     ),


                     //trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),

                     onTap: (){
                       Navigator.push(
                         context,
                         MaterialPageRoute(builder: (context)=> AssignProductScreen(worker: worker),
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


    void saveOrder() {
      if (_productNameController.text
          .trim()
          .isEmpty || _quantityController.text
          .trim()
          .isEmpty || _priceController.text
          .trim()
          .isEmpty || _sizeController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please Fill in Product Name , Quantity and price'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }



      //convert quantity and price to numbers

      final double quantity = double.parse(_quantityController.text.trim());

      final double pricePerPis = double.parse(_priceController.text.trim());

      final double totalPrice = pricePerPis*12*quantity;

      final String batchNo = WorkerDatabase.nextBatchNo();


      WorkerDatabase.addOrder(
        AssignedOrder(

          batchNo: batchNo,
          workerId: widget.worker.id,
          productName: _productNameController.text.trim(),
          quantity: _quantityController.text.trim(),
          size : _sizeController.text.trim(),
          price: _priceController.text.trim(),
          totalPrice: totalPrice,
          deadline: dateController.text,
          descripton: _descriptionController.text
              .trim()
              .isEmpty ? 'N/A' : _descriptionController.text.trim(),

          assignedDate: DateTime.now(),
        ),
      );


      NotificationDatabase.add(
          type: NotificationType.update,
          target: NotificationTarget.workers,
          icon: Icons.assignment_turned_in_outlined,
          title: 'New Order Assigned ($batchNo)',
          message: '${_productNameController.text.trim()} (${_quantityController.text.trim()} Dozen) assigned to ${widget.worker.name}.',
      );


      //clear form

      _productNameController.clear();
      _quantityController.clear();
      _sizeController.clear();
      _priceController.clear();
      _descriptionController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(
            'Order Assigned to ${widget.worker.name} Successfully!', style: TextStyle(color: Colors.black87)),
          backgroundColor: const Color(0xFF15966A),
        ),
      );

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
                  onPressed: saveOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF15966A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Add', style: TextStyle(color: Colors.white, fontSize: 16)),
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


  Future<void> calculateTotal(List<AssignedOrder> orders) async{

    //pop up screen to select date range

    final DateTimeRange? range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        helpText: 'Select Date Range',
        saveText: 'Calculate',
    );

    if (range == null)
      return;

    final dateFormat = DateFormat('dd/MM/yyyy');

    double total = 0;
    int count = 0;

    for(final order in orders){
      final date = dateFormat.parse(order.deadline);

      if(!date.isBefore(range.start) && !date.isAfter(range.end)){

        total += order.totalPrice;
        count++;
      }
    }


    if(!mounted)
      return;

    showDialog(
        context: context,
        builder: (dialogContext)=> AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),

          title: const Text('Total Calculation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                '${dateFormat.format(range.start)} -> ${dateFormat.format(range.end)}',
                style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade400 : Colors.grey.shade600),
              ),


              const SizedBox(height: 16),

              Text(
                'Total: ৳${total.toStringAsFixed(0)}',
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],

          ),

          actions: [
            TextButton(
                onPressed: ()=> Navigator.pop(dialogContext),
                child: const Text('Close'),
            ),
          ],

        ),
    );

  }





  @override

  Widget build(BuildContext context){

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    List<AssignedOrder> workerOrder = WorkerDatabase.assignedOrders.where((order) => order.workerId == widget.worker.id).toList();

    return Scaffold(

      backgroundColor: isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.grey.shade50,
      appBar: AppBar(

        title: Text('${widget.worker.name}\'s Orders'),

        backgroundColor: const Color(0xFF15966A),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),


      body: workerOrder.isEmpty? const Center(
        child: Text('No orders assigned yet..',
        style: TextStyle(color: Colors.grey , fontSize: 16),
        ),
      )
          : ListView.builder(

          padding: const EdgeInsets.all(16),
          itemCount: workerOrder.length,
          itemBuilder: (context , index){
            final order = workerOrder[index];

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(

                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
               // boxShadow:
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.productName,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: onSurface),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                'Size: ${order.size}',
                                style:  TextStyle(fontSize: 14, color: isDark ? Colors.blue.shade300 : Colors.blue),
                              ),
                            ],
                          ),
                      ),

                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 10 , vertical: 4),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.blue.shade900 : Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),

                            child: Text(
                              '${order.quantity} Dozen',
                              style: TextStyle(color: isDark ? Colors.blue.shade200 : Colors.blue.shade700, fontWeight: FontWeight.bold , fontSize: 12),
                            ),
                          ),

                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.green.shade900.withOpacity(0.45) : Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),

                            child: Text(
                              'Total: ৳${order.totalPrice.toStringAsFixed(0)}',
                              style: TextStyle(color: isDark ? Colors.green.shade200 : Colors.green.shade700 , fontSize: 12 , fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),


                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(Icons.calendar_today,size: 14, color: Colors.grey),

                      const SizedBox(width: 6),

                      Text(
                        'Deadline : ${order.deadline}',
                        style: TextStyle(
                          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),

                  if (order.descripton.isNotEmpty && order.descripton != 'N/A')...[

                    const SizedBox(height: 8),

                    Text(
                      'Note: ${order.descripton}',
                      style: TextStyle(
                        color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ],


                ],
              ),

            );
          },
      ),


      bottomNavigationBar: workerOrder.isEmpty
          ? null
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Material(
            color: const Color(0xFF15966A),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => calculateTotal(workerOrder),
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
