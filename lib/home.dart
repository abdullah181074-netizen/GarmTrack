import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'production.dart';
import 'workers.dart';
import 'notification.dart';



class LedgerEntry{
  final String id;
  final String title;
  final double amount;
  final String type;    //'cost' or 'recieve'

  LedgerEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
});
}



class DailyLedgerRecord{
  final String date;
  final List<LedgerEntry> entries;

  DailyLedgerRecord({
    required this.date,
    required this.entries,
});
}


//storage for saved records

List<DailyLedgerRecord> globalLedgerRecords = [];

//un saved items don't disappear after coming back

List<LedgerEntry> sessionEntries = [];

// RANDOMIZED HANGER PATTERN PAINTER (PROFESSIONAL TEXTILE LOOK)
class HangerPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const double spacing = 50.0; // Distance between base pattern points

    for (double y = -20; y < size.height + spacing; y += spacing) {
      for (double x = -20; x < size.width + spacing; x += spacing) {

        // Deterministic pseudo-random generation based on coordinates (prevents jitter)
        double seed1 = sin(x * 12.9898 + y * 78.233);
        double seed2 = cos(x * 45.164 + y * 32.726);
        double seed3 = sin(x * 85.11 + y * 19.88);

        // Random position offsets (scatters the hangers naturally)
        double offsetX = seed1 * 18.0;
        double offsetY = seed2 * 14.0;

        // Random rotation angle (tilts hangers at different angles like printed fabric)
        double angle = seed3 * 0.6; // Radians (approx -30° to +30°)

        canvas.save();
        canvas.translate(x + offsetX, y + offsetY);
        canvas.rotate(angle);

        // Draw individual hanger centered at (0, 0)
        final path = Path();
        const double hangerWidth = 30.0;
        const double hangerHeight = 16.0;

        // Top Hook
        path.moveTo(0, -hangerHeight / 2);
        path.quadraticBezierTo(4, -hangerHeight / 2 - 5, 0, -hangerHeight / 2 - 9);

        // Hanger Triangle Body
        path.moveTo(0, -hangerHeight / 2);
        path.lineTo(-hangerWidth / 2, hangerHeight / 2);
        path.lineTo(hangerWidth / 2, hangerHeight / 2);
        path.close();

        canvas.drawPath(path, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


// BKASH-STYLE WAVE CLIPPER
class FabricWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 16);

    var firstControlPoint = Offset(size.width * 0.25, size.height);
    var firstEndPoint = Offset(size.width * 0.5, size.height - 8);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    var secondControlPoint = Offset(size.width * 0.75, size.height - 16);
    var secondEndPoint = Offset(size.width, size.height - 6);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => HomeScreenState();
}

class HomeScreenState extends State<Home> {


  String fmtCount(double value){
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }


   String _garmentsName = '';

  @override
  void initState() {
    super.initState();
    final initialPage = (infiniteMultiplier ~/ 2) * bannerImages.length;
    pageController = PageController(initialPage: initialPage);
    currentBannerIndex = 0;
    startAutoSlideTImer();
    _loadGarmentsName();
  }


  Future<void> _loadGarmentsName() async {
    try{
      final user = FirebaseAuth.instance.currentUser;

      debugPrint('Current UID: ${user?.uid}');

      if(user == null) return;

      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      debugPrint('Doc exists : ${doc.exists} , Data: ${doc.data()}');

      final name = doc.data()?['garmentsName']?.toString().trim();

      if(name !=null && name.isNotEmpty && mounted){
        setState(() {
          _garmentsName = name;
        });
      }
    } catch (e){
      debugPrint('Error loading garmentsName: $e');
    }
  }



  List<AssignedOrder> getActiveOrders(String garmentsName){
    var baseOrders = WorkerDatabase.ordersForGarments(garmentsName);

    if(baseOrders.isEmpty){
      baseOrders = WorkerDatabase.assignedOrders;
    }

    if(archivedProductionOrders.value.isEmpty){
      return baseOrders;
    }


    final archivedSet = archivedProductionOrders.value
    .map((o)=> '${o.batchNo}__${o.workerId}__${o.productName}')
    .toSet();

    return baseOrders
        .where((o)=> !archivedSet
          .contains('${o.batchNo}__${o.workerId}__${o.productName}'))
        .toList();
  }



  //new add
  void openProductionScreen({ProductionFilter? initialFilter}){
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context)=> ProductionScreen(
                adminGarmentsName: 'Al Selim Garments',
                initialFilter: initialFilter,
                showBackButton: true,
            ),
        ),
    );
  }

  late final PageController pageController;
  int currentBannerIndex = 0;
  Timer? autoSlideTimer;

  static const int infiniteMultiplier = 100000;

  List<String> bannerImages = [
    'https://images.unsplash.com/photo-1556905055-8f358a7a47b2?w=800&q=80',
    'https://images.unsplash.com/photo-1489987707025-afc232f7ea0f?w=800&q=80',
    'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=800&q=80',
  ];



  @override
  void dispose() {
    autoSlideTimer?.cancel();
    pageController.dispose();
    super.dispose();
  }

  void startAutoSlideTImer() {
    autoSlideTimer?.cancel();
    if (bannerImages.length <= 1) return;

    autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;

      if (pageController.hasClients && bannerImages.isNotEmpty) {
        final nextpage = pageController.page!.round() + 1;
        pageController.animateToPage(
          nextpage,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> pickImageFromGallery(StateSetter setModalState) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setModalState(() {
        bannerImages.add(image.path);
      });

      setState(() {
        startAutoSlideTImer();
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color surfaceColor = Theme.of(context).scaffoldBackgroundColor;

    final Color  onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: surfaceColor,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // REDUCED HEIGHT GREEN HEADER WITH HANGER PATTERN TEXTURE
            ClipPath(
              clipper: FabricWaveClipper(),
              child: Container(
                width: double.infinity,
                height: 100, // Reduced height here
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF0D6B4A),
                      Color(0xFF15966A),
                      Color(0xFF1EBB85),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: HangerPatternPainter(),
                      ),
                    ),
                    Positioned(
                      right: -20,
                      top: -20,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.06),
                        ),
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.12),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.store,
                                    color: Color(0xFF15966A),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children:  [
                                    Text(
                                      _garmentsName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 1),
                                    Text(
                                      'Track Every Stitch',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () async{
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => const NotificationScreen(),
                                    ),
                                  );

                                  NotificationDatabase.markAllRead();
                                },
                                borderRadius: BorderRadius.circular(10),

                                child: ValueListenableBuilder<int>(
                                    valueListenable: NotificationDatabase.changes,
                                    builder: (context , _ , __){
                                      final bool showYellowDot = !NotificationDatabase.dotDismissed && NotificationDatabase.unreadCount > 0;

                                      return Stack(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(7),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.2),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(
                                                color: Colors.white.withOpacity(0.3),
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.notifications_outlined,
                                              color: Colors.white,
                                              size: 22,
                                            ),
                                          ),
                                          if(showYellowDot)
                                          Positioned(
                                            right: 7,
                                            top: 7,
                                            child: Container(
                                              width: 7,
                                              height: 7,
                                              decoration: const BoxDecoration(
                                                color: Colors.deepOrangeAccent,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    }
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),


            // MAIN PAGE BODY CONTENT
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  const SizedBox(height: 10),

                  // Financial ledger Container
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Cost Manager",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AllLedgerRecordsScreen()),
                          );
                        },
                        child: const Text(
                          "View All",
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF15966A)),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const DailyLedgerEnteryScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF15966A).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF15966A).withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF15966A),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Daily Cost & Receive Manager",
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: onSurface),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    "Tap to manage",
                                    style: TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF15966A)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  ValueListenableBuilder<int>(
                      valueListenable: WorkerDatabase.changes,
                      builder: (context , _ , ___) {
                        return ValueListenableBuilder<List<AssignedOrder>>(
                          valueListenable: archivedProductionOrders,
                          builder: (context , ___, ____) {

                            final activeOrders = getActiveOrders("ALSelim Garments");


                            debugPrint('Active orders count: ${activeOrders.length}');

                            for(final o in activeOrders){
                              debugPrint('Orfer ${o.batchNo}: dozen =${o.quantityDozen} , done=${o.isCompleted}');
                            }


                            double totalQty = 0;
                            double completedQty = 0;
                            double pendingQty = 0;



                            for(final order in activeOrders){
                              totalQty += order.quantityDozen;

                              if(order.isCompleted){
                                completedQty += order.quantityDozen;
                              }
                              else{
                                pendingQty += order.quantityDozen;
                              }
                            }


                            return Row(
                              children: [
                                Expanded(
                                  child: buildStatusCard(
                                    title: "In Production",
                                    value: fmtCount(totalQty),
                                    icon: Icons.factory,
                                    iconColor: Colors.blue.shade400,
                                    bgColor: Colors.blue.shade50.withOpacity(0.5),
                                    onTap: ()=> openProductionScreen(initialFilter: ProductionFilter.all),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: buildStatusCard(
                                    title: "Completed",
                                    value: fmtCount(completedQty),
                                    icon: Icons.schedule,
                                    iconColor: Colors.green.shade400,
                                    bgColor: Colors.green.shade50.withOpacity(0.5),
                                    onTap: ()=> openProductionScreen(initialFilter: ProductionFilter.completed),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: buildStatusCard(
                                    title: "Pending",
                                    value: fmtCount(pendingQty),
                                    icon: Icons.warning_amber_rounded,
                                    iconColor: Colors.red,
                                    bgColor: Colors.red.shade50.withOpacity(0.5),
                                    onTap: ()=> openProductionScreen(initialFilter: ProductionFilter.pending),
                                  ),
                                ),
                              ],
                            );
                          }
                        );
                      }
                  ),

                  const SizedBox(height: 25),

                  if (bannerImages.isNotEmpty) buildImageSlider(),

                  const SizedBox(height: 90),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildImageSlider() {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            PageView.builder(
              controller: pageController,
              itemCount: bannerImages.isNotEmpty
                  ? bannerImages.length * infiniteMultiplier
                  : 0,
              onPageChanged: (index) {
                setState(() {
                  currentBannerIndex = index % bannerImages.length;
                });
              },
              itemBuilder: (context, index) {
                final actualIndex = index % bannerImages.length;
                final imagePath = bannerImages[actualIndex];
                bool isNetwork = imagePath.startsWith('http');

                return isNetwork
                    ? Image.network(
                  imagePath,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) =>
                      buildErrorPlaceholder(),
                )
                    : Image.file(
                  File(imagePath),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) =>
                      buildErrorPlaceholder(),
                );
              },
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: Colors.black.withOpacity(0.4),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: showBannersettingsBottomSheet,
                  child: const Padding(
                    padding: EdgeInsets.all(6.0),
                    child: Icon(Icons.settings, color: Colors.white, size: 18),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  bannerImages.length,
                      (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: currentBannerIndex == index ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: currentBannerIndex == index
                          ? Colors.white
                          : Colors.white.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildErrorPlaceholder() {

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? Colors.grey.shade900 : Colors.grey.shade200,
      child: const Center(
        child: Icon(Icons.broken_image, color: Colors.grey, size: 40),
      ),
    );
  }

  void showBannersettingsBottomSheet() {
    final TextEditingController urlController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text(
                    "Customize Banner Images",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 180),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: bannerImages.length,
                      itemBuilder: (context, index) {
                        final path = bannerImages[index];
                        bool isNet = path.startsWith('http');

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: isNet
                                ? Image.network(path,
                                width: 50,
                                height: 40,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                const Icon(Icons.error))
                                : Image.file(File(path),
                                width: 50,
                                height: 40,
                                fit: BoxFit.cover),
                          ),
                          title: Text(
                            "Slide ${index + 1}",
                            style:
                            const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            path,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: IconButton(
                            onPressed: () {
                              setModalState(() {
                                bannerImages.removeAt(index);
                              });
                              setState(() {
                                if (currentBannerIndex >=
                                    bannerImages.length &&
                                    bannerImages.isNotEmpty) {
                                  currentBannerIndex =
                                      bannerImages.length - 1;
                                }
                              });
                              startAutoSlideTImer();
                            },
                            icon: const Icon(Icons.delete,
                                color: Colors.grey),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side:
                        const BorderSide(color: Color(0xFF15966A)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () =>
                          pickImageFromGallery(setModalState),
                      icon: const Icon(Icons.photo_library,
                          color: Color(0xFF15966A)),
                      label: const Text(
                        "Upload Image from Gallery",
                        style: TextStyle(
                            color: Color(0xFF15966A),
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(
                      child: Text("OR",
                          style: TextStyle(
                              color: Colors.grey, fontSize: 12))),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlController,
                    decoration: InputDecoration(
                      labelText: "Paste Image URL",
                      hintText: "https://example.com/image.jpg",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15966A),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        if (urlController.text.trim().isNotEmpty) {
                          setModalState(() {
                            bannerImages
                                .add(urlController.text.trim());
                            urlController.clear();
                          });
                          setState(() {});
                          startAutoSlideTImer();
                        }
                      },
                      child: const Text(
                        "Add from URL",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold),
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

  Widget buildStatusCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onTap,
  }) {

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Material(
      color: isDark ? iconColor.withOpacity(0.16) : bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,

        child:  Container(
        height: 145,
        padding: const EdgeInsets.all(12),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: iconColor, size: 25),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}



class DailyLedgerEnteryScreen extends StatefulWidget{
  const DailyLedgerEnteryScreen({super.key});

  @override
  State<DailyLedgerEnteryScreen> createState()=> DailyLedgerEnteryScreenState();
}


class DailyLedgerEnteryScreenState extends State<DailyLedgerEnteryScreen>{

  String selectedType = 'Cost';   //Default

  final TextEditingController titleController = TextEditingController();
  final TextEditingController  amountController = TextEditingController();

  late final String fixedDateString;
  
  
  Future<void> saveLedgerToFirestore() async{
    final uid = FirebaseAuth.instance.currentUser?.uid;
    
    if(uid == null){
      throw Exception('User is not logged in');
    }
    
    final now = DateTime.now();
    
    final dateId = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';

    final docRef = FirebaseFirestore.instance.collection('dailyLedger').doc('${uid}_$dateId');

    await FirebaseFirestore.instance.runTransaction((transaction) async{
      final snapshot = await transaction.get(docRef);

      List<dynamic> existingEntries = [];

      if(snapshot.exists){
        existingEntries = List<dynamic>.from(snapshot.data()?['entries'] ?? []);
      }


      final newEntries = sessionEntries.map((entry) {
        return{
          'id' : entry.id,
          'title' : entry.title,
          'amount' : entry.amount,
          'type' : entry.type,
        };
      }).toList();

      transaction.set(
        docRef,
        {
          'ownerUid' : uid,
          'date' : fixedDateString,
          'entries' : [...existingEntries, ...newEntries],
          'updateAt' : FieldValue.serverTimestamp(),
        },

        SetOptions(merge: true),
      );
    });
  }



  Future<void> loadLedgerFromFirestore() async{

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if(uid == null) return;

    try{

      final snapshot = await FirebaseFirestore.instance.collection('dailyLedger').where('ownerUid' , isEqualTo: uid).get();

      globalLedgerRecords.clear();

      for(final doc in snapshot.docs){

        final data =doc.data();

        final entries = (data['entries'] as List<dynamic>? ?? [])
            .map((entry) {
          return LedgerEntry(
            id: entry['id'] ?? '',
            title: entry['title'] ?? '',
            amount: (entry['amount'] as num).toDouble(),
            type: entry['type'] ?? 'Cost',
          );
        }).toList();


        globalLedgerRecords.add(
          DailyLedgerRecord(
              date: data['date'] ?? '',
              entries: entries,
          ),
        );
      }


      globalLedgerRecords.sort(
          (a,b) => b.date.compareTo(a.date),
      );

      if(mounted){
        setState(() {});
      }
    } catch (e) {
      debugPrint('Ledger loading error: $e');
    }
  }

  @override

  void initState(){
    super.initState();
    final now = DateTime.now();
    fixedDateString = "${now.day.toString().padLeft(2,'0')} ${getMonthName(now.month)} ${now.year}";

    loadLedgerFromFirestore();
  }

  String getMonthName(int month){
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month-1];
  }

  void addEntry(){
    if(titleController.text.trim().isEmpty || amountController.text.trim().isEmpty)
      return;

    final amount = double.tryParse(amountController.text.trim()) ?? 0.0;

    setState(() {
      sessionEntries.add(
        LedgerEntry(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: titleController.text.trim(),
          amount : amount,
          type: selectedType,
        ),
      );

      titleController.clear();
      amountController.clear();
    });
  }


  void removeEntry(String id){
    setState(() {
      sessionEntries.removeWhere((item)=> item.id == id);
    });
  }


  void editEntryDialog(LedgerEntry entry){
    final editTitleController = TextEditingController();
    final editAmountController = TextEditingController();


    showDialog(
        context: context,
        builder: (ctx){
          return AlertDialog(
            title: const Text("Edit Entry"),

            content: Column(
              mainAxisSize: MainAxisSize.min,

              children: [
                TextField(
                  controller: editTitleController,
                  decoration: const InputDecoration(labelText: "Item Name"),
                ),

                const SizedBox(height: 10),
                 TextField(
                   controller: editAmountController,
                   keyboardType: TextInputType.number,
                   decoration: const InputDecoration(labelText: "Amount (৳)"),
                 ),
              ],
            ),

            actions: [
              TextButton(
              onPressed: ()=> Navigator.pop(ctx),
                  child: const Text("Cancel"),
              ),

              ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF15966A)),
                  onPressed: (){
                    final newTitle = editTitleController.text.trim();
                    final newAmount = double.tryParse(editAmountController.text.trim()) ?? entry.amount;

                    if(newTitle.isNotEmpty){
                      setState(() {
                        final index = sessionEntries.indexWhere((item) => item.id == entry.id);

                        if(index >= 0){
                          sessionEntries[index] = LedgerEntry(
                              id: entry.id,
                              title: newTitle,
                              amount: newAmount,
                              type: entry.type,
                          );
                        }
                      });

                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text("Update" , style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
    );
  }


  double get totalCostAmount{
    return sessionEntries.where((e) => e.type == 'Cost').fold(0.0, (sum, item) => sum + item.amount);
  }


  double get totalReceiveAmount{
    return sessionEntries.where((e) => e.type == 'Receive').fold(0.0, (sum, item) => sum + item.amount);
  }


  Future<void> saveLedgerRecord() async{

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if(sessionEntries.isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(content: Text("Please add at least one item before Saving!", style: TextStyle(color: isDark ? Colors.white : Colors.black87)), backgroundColor: primaycolor),
      );

      return;
    }

    try{

      await saveLedgerToFirestore();

      final existingIndex = globalLedgerRecords.indexWhere((r) => r.date == fixedDateString);

      if(existingIndex >= 0){
        globalLedgerRecords[existingIndex].entries.addAll(List.from(sessionEntries));
      }

      else{
        globalLedgerRecords.add(
          DailyLedgerRecord(
            date: fixedDateString,
            entries: List.from(sessionEntries),
          ),
        );
      }

      //latest date stays on Top
      globalLedgerRecords.sort((a,b) => b.date.compareTo(a.date));

      sessionEntries.clear();

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saved Successfully", style: TextStyle(color: isDark ? Colors.white : Colors.black87)),backgroundColor: Color(0xFF15966A)),
      );

      Navigator.pop(context);
    } catch (e) {

      debugPrint('Ledger save error : $e');

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save ledger: $e'),
        backgroundColor: Colors.redAccent,
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context){
    const primaryColor = Color(0xFF15966A);

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: const Text("Daily Financial Manager"),
        centerTitle: true,
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
              ),

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                   Text(
                    "Date: ",
                    style: TextStyle(fontWeight: FontWeight.bold, color: onSurface),
                  ),

                  Text(
                    fixedDateString,
                    style: TextStyle(fontWeight: FontWeight.bold , color: onSurface),
                  ),
                ],
              ),
            ),


            //start from line 974

            const SizedBox(height: 16),


            //cost or Recieve selection

            Row(
              children: [
                Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedType == 'Cost' ? Colors.red : (isDark ? Colors.grey.shade800 : Colors.grey.shade100),
                        foregroundColor: selectedType == 'Cost' ? Colors.white : onSurface,
                        elevation: 0,
                      ),
                        onPressed: () => setState(()=> selectedType = 'Cost'),
                        child: const Text("Cost Section"),
                    ),
                ),


                const SizedBox(width: 10),

                Expanded(
                child: ElevatedButton(

                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedType == 'Receive' ? primaryColor : (isDark ? Colors.grey.shade800 : Colors.grey.shade100),
                    foregroundColor: selectedType == 'Receive' ? Colors.white : onSurface,
                    elevation: 0,
                  ),
                    onPressed: ()=> setState(()=> selectedType = 'Receive'),
                    child: const Text("Receive Section"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            //input fields

            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: "Item ($selectedType)",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),


            const SizedBox(height: 10),

            TextField(
              controller: amountController,
              decoration: InputDecoration(
                labelText: "Amount (৳)",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),


            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                  onPressed: addEntry,
                  child: Text(
                      "Add to $selectedType List",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
              ),
            ),


            const SizedBox(height: 20),

            const Text("Entries List:" , style: TextStyle(fontWeight: FontWeight.bold , fontSize: 15)),

            const SizedBox(height: 8),

            //Entries List view

            Expanded(
                child: sessionEntries.isEmpty
                    ? Center(child: Text("No Items added yet" , style: TextStyle(color: Colors.grey.shade500)))
                    : ListView.builder(

                    itemCount: sessionEntries.length,
                    itemBuilder: (context, index){
                      final entry = sessionEntries[index];
                      final isCost = entry.type == 'Cost';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            isCost ? Icons.arrow_upward : Icons.arrow_downward,
                            color: isCost ? Colors.red : primaryColor,
                          ),

                          title: Text(entry.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("Type: ${entry.type}"),

                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,

                            children: [
                              Text("৳${entry.amount.toStringAsFixed(2)}"  , style: const TextStyle(fontWeight: FontWeight.bold , fontSize: 14)),

                              const SizedBox(width: 4),

                              IconButton(
                                icon : const Icon(Icons.edit, color: primaryColor , size: 20),
                                onPressed: ()=> editEntryDialog(entry),
                              ),

                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                onPressed: ()=> removeEntry(entry.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                ),
            ),


            //separate total summaries

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),

              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      const Text("Total Cost:" , style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red)),
                      Text("৳${totalCostAmount.toStringAsFixed(2)}" , style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold , color: Colors.red)),
                    ],
                  ),


                  const Divider(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total Receive: ", style: TextStyle(fontWeight: FontWeight.bold , fontSize: 14, color: primaryColor)),
                      Text("৳${totalReceiveAmount.toStringAsFixed(2)}" , style: TextStyle(fontWeight: FontWeight.bold , fontSize: 15, color: primaryColor)),
                    ],
                  ),
                ],
              ),
            ),


            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: primaryColor , shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: saveLedgerRecord,
                  child: const Text("Save" , style: TextStyle(color: Colors.white ,fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 25),     //last space created
          ],
        ),
      ),
    );
  }
}



class AllLedgerRecordsScreen extends StatelessWidget {
  const AllLedgerRecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF15966A);

    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: const Text("All Saved Records"),
        centerTitle: true,
      ),
      body: globalLedgerRecords.isEmpty
          ? Center(child: Text("No saved records found.", style: TextStyle(color: Colors.grey.shade600)))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: globalLedgerRecords.length,
        itemBuilder: (context, index) {
          final record = globalLedgerRecords[index];

          // Separate Cost and Receive entries
          final costEntries = record.entries.where((e) => e.type == 'Cost').toList();
          final receiveEntries = record.entries.where((e) => e.type == 'Receive').toList();

          double totalCost = costEntries.fold(0.0, (sum, item) => sum + item.amount);
          double totalReceive = receiveEntries.fold(0.0, (sum, item) => sum + item.amount);
          double netBalance = totalReceive - totalCost;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: ExpansionTile(
              title: Text(
                "Date: ${record.date}",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: onSurface),
              ),
              subtitle: Text(
                "Net Balance: ৳${netBalance.toStringAsFixed(2)}",
                style: TextStyle(fontSize: 13, color: netBalance >= 0 ? primaryColor : Colors.red, fontWeight: FontWeight.w600),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Receive Money Section
                      const Text(
                        "Receive Money Section",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: primaryColor),
                      ),
                      const SizedBox(height: 6),
                      receiveEntries.isEmpty
                          ? const Padding(
                        padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
                        child: Text("No receive entries recorded.", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      )
                          : Column(
                        children: [
                          ...receiveEntries.map((e) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(e.title, style: const TextStyle(fontSize: 13)),
                                Text("৳${e.amount.toStringAsFixed(2)}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )),
                          const Divider(height: 12),
                          // Total Receive Subtotal at the end of Receive Section
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Total Receive:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: primaryColor)),
                                Text("৳${totalReceive.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: primaryColor)),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      const Divider(height: 40),

                      const SizedBox(height: 15),

                      // Cost Money Section
                      const Text(
                        "Cost Money Section",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red),
                      ),
                      const SizedBox(height: 6),
                      costEntries.isEmpty
                          ? const Padding(
                        padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
                        child: Text("No cost entries recorded.", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      )
                          : Column(
                        children: [
                          ...costEntries.map((e) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(e.title, style: const TextStyle(fontSize: 13)),
                                Text("৳${e.amount.toStringAsFixed(2)}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )),
                          const Divider(height: 12),
                          // Total Cost Subtotal at the end of Cost Section
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Total Cost:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red)),
                                Text("৳${totalCost.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}