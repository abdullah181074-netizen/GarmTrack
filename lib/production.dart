import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'workers.dart';


const Color primaycolor = Color(0xFF15966A);
const Color pendingColor = Color(0xFFE53935);

enum ProductionFilter {all , pending , completed }

class Stats{
  double total = 0;
  double done = 0;
  int count = 0;
  int doneCount = 0;

  double get pending => total - done;
  int get pendingCount => count - doneCount;
  double get progess => total == 0? 0.0 : done / total;
}



class ProductScreen extends StatefulWidget{

  final String adminGarmentsName;
  //final bool showAppBar;

  const ProductScreen({
    super.key,
    required this.adminGarmentsName,
    //this.showAppBar = true,
  });


  @override
  State<ProductScreen> createState()=> ProductScreenState();

}


class ProductScreenState extends State<ProductScreen>{

  final searchController = TextEditingController();
  String searchQuery = '';
  ProductionFilter filter = ProductionFilter.all;


  @override
  void dispose(){
    searchController.dispose();
    super.dispose();
  }


  String fmt(double value){
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  Stats calStats(List<AssignedOrder> base){    //new thing to learn

    final s = Stats();

    for(final 0 in base){
      s.count++;
      s.total += o.quantityDozen;

      if(o.isCompleted){
        s.doneCount++;
        s.done += o.quantityDozen;
      }
    }

    return s;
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


  void setCompleted(AssignedOrder order , bool completed){
    WorkerDatabase.isCompleted(order, completed);


  }

}