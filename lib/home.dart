import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'package:image_picker/image_picker.dart';


class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => HomeScreenState();
}

class HomeScreenState extends State<Home> {
  int inProductionCount = 1000;
  int completeCount = 700;
  int pendingCount = 300;

  void updateProductionStates({int? production, int? completed, int? pending}) {
    setState(() {
      if (production != null) inProductionCount = production;
      if (completed != null) completeCount = completed;
      if (pending != null) pendingCount = pending;
    });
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
  void initState() {
    super.initState();
    final initialPage = (infiniteMultiplier ~/ 2) * bannerImages.length;
    pageController = PageController(initialPage: initialPage);
    currentBannerIndex = 0;
    startAutoSlideTImer();
  }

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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // GREEN TOP HEADER WITH GARMENTS NAME & NOTIFICATION BUTTON
            Container(
              width: double.infinity,
              color: const Color(0xFF15966A),
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 20,
                bottom: 35,
                left: 20,
                right: 20,
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left Side: White Logo Box & Brand Name
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.store,
                          color: Color(0xFF15966A),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            "AL-Selim Garments",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Track Every Stitch',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Right Side: Translucent White Notification Button
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        print("Notification Button Clicked!");
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.notifications_outlined,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.amber,
                                shape: BoxShape.circle,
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

            // MAIN PAGE BODY CONTENT
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 5),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "Welcome Back! 👋 ",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Noman",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Here's your business overview for today.",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: buildStatusCard(
                          title: "In Production",
                          value: inProductionCount.toString(),
                          icon: Icons.factory,
                          iconColor: Colors.blue.shade400,
                          bgColor: Colors.blue.shade50.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: buildStatusCard(
                          title: "Completed",
                          value: completeCount.toString(),
                          icon: Icons.schedule,
                          iconColor: Colors.green.shade400,
                          bgColor: Colors.green.shade50.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: buildStatusCard(
                          title: "Pending",
                          value: pendingCount.toString(),
                          icon: Icons.warning_amber_rounded,
                          iconColor: Colors.red,
                          bgColor: Colors.red.shade50.withOpacity(0.5),
                        ),
                      ),
                    ],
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
    return Container(
      color: Colors.grey.shade200,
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
      backgroundColor: Colors.white,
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
                  const Text(
                    "Customize Banner Images",
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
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
  }) {
    return Container(
      height: 145,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: iconColor, size: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}