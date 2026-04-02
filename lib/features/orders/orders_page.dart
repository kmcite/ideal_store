import 'package:ideal_store/main.dart';
import 'package:ideal_store/utils/extensions.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  /// UI
  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: client.appOrders.watch(),
      builder: (context, snapshot) {
        final orders = snapshot.data ?? [];
        return Scaffold(
          appBar: AppBar(
            title: Text('Orders'),
            // suffixes: [
            //   FHeaderAction(
            //     onPress: () {},
            //     icon: Icon(Icons.dashboard),
            //   ),
            //   FHeaderAction(
            //     onPress: () {},
            //     icon: Icon(Icons.account_box_sharp),
            //   ),
            // ],
          ),
          body: SafeArea(
            child: ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: orders.elementAt(index).text(),
                );
              },
              physics: BouncingScrollPhysics(),
            ),
          ),
        );
      },
    );
  }
}

// class OrderTile extends StatefulWidget {
//   final AppOrder order;
//   const OrderTile({super.key, required this.order});

//   @override
//   State<OrderTile> createState() => _OrderTileState();
// }

// class _OrderTileState extends State<OrderTile> {
//   late ProductsRepository productsRepository = depend();
//   Iterable<Product> get products => productsRepository.getAll();
//   AppOrder get order => widget.order;

//   void onOrderStatusChanged(OrderStatus? orderStatus) {}
//   void onProductChanged(Product? product) {}

//   @override
//   Widget build(BuildContext context) {
//     return ListTile(
//       title: order.text(),
//       subtitle: Column(
//         children: [
//           DropdownButtonFormField(
//             value: order.orderStatus,
//             items: OrderStatus.values
//                 .map(
//                   (status) => DropdownMenuItem(
//                     value: status,
//                     child: status.name.toUpperCase().text(),
//                   ),
//                 )
//                 .toList(),
//             onChanged: onOrderStatusChanged,
//           ),
//           SizedBox(
//             height: 400,
//             child: GridView.count(
//               crossAxisCount: 2,
//               children: order.products
//                   .map(
//                     (eachProductID) => products.where(
//                       (element) {
//                         return element.id == eachProductID.id;
//                       },
//                     ),
//                   )
//                   .map(
//                     (eachProduct) => eachProduct.text(),
//                   )
//                   .toList(),
//             ),
//           ),
//           DropdownButtonFormField(
//             items: products
//                 .map(
//                   (e) => DropdownMenuItem(
//                     value: e,
//                     child: e.name.text(),
//                   ),
//                 )
//                 .toList(),
//             onChanged: onProductChanged,
//           ),
//         ],
//       ),
//     );
//   }
// }
