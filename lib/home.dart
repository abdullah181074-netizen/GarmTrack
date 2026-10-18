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




  //Banner State Management with large initial page for infinite smooth looping

  late final PageController = pageController;
  int currentBannerIndex = 0;
  Timer? autoSlideTimer;

  //large multiplier to simulate infinite scrolling for both direction

  static const int infiniteMultiplier = 100000;


  //initially a build-in image for dynamic sliding

  List<String> bannerImages = [
    'https://images.unsplash.com/photo-1556905055-8f358a7a47b2?w=800&q=80',
    'https://images.unsplash.com/photo-1489987707025-afc232f7ea0f?w=800&q=80',
    'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=800&q=80',
  ];


  @override
  void initState(){
    super.initState();

    final initialPage = (infiniteMultiplier ~/ 2)* bannerImages.length;  //can't understand the ~/ 2

    pageController = PageController(initialPage: initialPage);

    currentBannerIndex = 0;

    startAutoSlideTimer();
  }


  @override
  void dispose(){
    autoSlideTimer ?.cancel();
    pageController.dispose();
    super.dispose();
  }


  void startAutoSlideTImer(){
    autoSlideTimer?.cancel();

    if(bannerImages.length <= 1)
      return;

    autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (timer){

      if(!mounted)
        return;

      if(pageController.hasClients && bannerImages.isNotEmpty){

        final nextpage = pageController.page!.round() +1 //can't understand this line
        pageController.animateToPage(
          nextpage,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }



  //pick image from gallery
  Future<void> pickImageFromGallery(StateSetter setModalState) async{

    final ImagePicker picker = ImagePicker();
    final XFile ? image = await picker.pickImage(source: ImageSource.gallery);

    if(image != null){
      setModalState((){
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
      body: SafeArea( // Added SafeArea so it doesn't hide under phone status bars
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TOP HEADER ROW (Fixed spacing so notification goes to the right)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left Side: Logo & Brand Name
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.store,
                            color: Colors.blueAccent,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              "AL-Selim Garments",
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Track Every Stitch',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),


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
                                border: Border.all(color: Colors.grey.shade200),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.notifications_outlined, size: 24),
                            ),
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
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


                const SizedBox(height: 25),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const[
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
                        )
                    )

                  ],
                )

              ],
            ),
          ),
        ),
      ),
    );
  }




  Widget buildImageSlider(){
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

                itemCount: bannerImages.isNotEmpty? bannerImages.length * infiniteMultiplier: 0,

                onPageChanged: (index){
                  setState(() {
                    currentBannerIndex = index % bannerImages.length;
                  });
                },


                itemBuilder: (context , index){

                  final actualIndex = index % bannerImages.length;
                  final imagePath = bannerImages[actualIndex]
                  bool isNetwork = imagePath.startsWith('http');


                  return isNetwork
                      ? Image.network(
                    imagePath,
                    fit: BoxFit.cover,

                    width: double.infinity,

                    errorBuilder: (context , error, stackTrace) => buildErrorPlaceholder(),
                  )
                      : Image.file(
                    File(imagePath),
                    fit: BoxFit.cover,
                    width: double.infinity,

                    errorBuilder: (context, error, stackTrace) => buildErrorPlaceholder(),
                  );
                },
            ),


            //top right settings button

            Positioned(

                top: 10,
                right: 10,

                child: Material(
                  color: Colors.black.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(20),

                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: showBannerSettingsBottomSheet,
                    child: const Padding(
                        padding: EdgeInsets.all(6.0),

                      child: Icon(Icons.settings, color: Colors.white, size: 18),
                    ),
                  ),
                ),
            ),

            //Dot Indicator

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

                        width: currentBannerIndex == index ? 16: 6,

                        height: 6,

                        decoration: BoxDecoration(
                          color: currentBannerIndex == index ? Colors.white : Colors.white.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ),
                ),
            ),

          ],
        ) ,
      ),

    );
  }




  Widget buildErrorPlaceholder(){
    return Container(
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(Icons.broken_image, color: Colors.grey, size: 40),
      ),
    );
  }








  Widget buildStatusCard({
    required String title,
    required String value,
    //required bool isPositive,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
}){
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