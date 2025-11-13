import 'package:flutter/material.dart';
import '../providers/cart_provider.dart';
import 'package:provider/provider.dart';

class ProductDetailScreen extends StatefulWidget {
	final Map<String, dynamic> productData;
	final String productId;

	const ProductDetailScreen({
		super.key,
		required this.productData,
		required this.productId,
	});

  @override
	State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}
class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;

  void _incrementQuantity() {
    setState(() {
      _quantity++;
    });
  }

	void _decrementQuantity() {
		if (_quantity > 1) {
			setState(() {
				_quantity--;
			});
		}
	}


	@override
	Widget build(BuildContext context) {
		final String name = widget.productData['name'] as String;
		final String description = widget.productData['description'] as String;
		final String imageUrl = widget.productData['imageUrl'] as String;
		final double price = (widget.productData['price'] as num).toDouble();
    final cart = Provider.of<CartProvider>(context, listen: false);
    
		return Scaffold(
			appBar: AppBar(title: Text(name)),
			body: SingleChildScrollView(
				child: Column(
					crossAxisAlignment: CrossAxisAlignment.stretch,
					children: [
						Image.network(
							imageUrl,
							height: 400,
							fit: BoxFit.cover,
							loadingBuilder: (context, child, progress) {
								if (progress == null) return child;
								return const SizedBox(
									height: 400,
									child: Center(child: CircularProgressIndicator()),
								);
							},
							errorBuilder: (context, error, stack) => const SizedBox(
								height: 400,
								child: Center(child: Icon(Icons.broken_image, size: 100)),
							),
						),
						Padding(
							padding: const EdgeInsets.all(16.0),
							child: Column(
								crossAxisAlignment: CrossAxisAlignment.start,
								children: [
									Text(
										name,
										style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
									),
									const SizedBox(height: 8),
									Text(
										'₱${price.toStringAsFixed(2)}',
										style: const TextStyle(
											fontSize: 24,
											fontWeight: FontWeight.w600,
											color: Colors.deepPurple,
										),
									),
									const SizedBox(height: 16),
									const Divider(thickness: 1),
									const SizedBox(height: 16),
									Text(
										'About this item',
										style: Theme.of(context).textTheme.titleLarge,
									),
									const SizedBox(height: 8),
									Text(
										description,
										style: const TextStyle(fontSize: 16, height: 1.5),
									),
										const SizedBox(height: 20),
										Row(
											mainAxisAlignment: MainAxisAlignment.center,
											children: [
												SizedBox(
													height: 48,
													width: 48,
													child: ElevatedButton(
														style: ElevatedButton.styleFrom(
															padding: EdgeInsets.zero,
															shape: const CircleBorder(),
															backgroundColor: const Color(0xFF4962BF),
															foregroundColor: Colors.white,
														),
														onPressed: _decrementQuantity,
														child: const Icon(Icons.remove),
													),
												),
												Padding(
													padding: const EdgeInsets.symmetric(horizontal: 20),
													child: Text(
														'$_quantity',
														style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
													),
												),
												SizedBox(
													height: 48,
													width: 48,
													child: ElevatedButton(
														style: ElevatedButton.styleFrom(
															padding: EdgeInsets.zero,
															shape: const CircleBorder(),
															backgroundColor: const Color(0xFF4962BF),
															foregroundColor: Colors.white,
														),
														onPressed: _incrementQuantity,
														child: const Icon(Icons.add),
													),
												),
											],
										),
										const SizedBox(height: 20),
										Padding(
											padding: const EdgeInsets.symmetric(horizontal: 8.0),
											child: ElevatedButton.icon(
												onPressed: () {
													cart.addItem(widget.productId, name, price, _quantity);
													ScaffoldMessenger.of(context).showSnackBar(
														SnackBar(
															content: Text('Added $_quantity x $name to cart!'),
															duration: const Duration(seconds: 2),
														),
													);
												},
												icon: const Icon(Icons.shopping_cart_outlined),
												label: const Text('Add to Cart'),
												style: ElevatedButton.styleFrom(
													minimumSize: const Size.fromHeight(56),
													padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 18),
													textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
													shape: RoundedRectangleBorder(
														borderRadius: BorderRadius.circular(12),
													),
												),
											),
											),
								],
							),
						),
					],
				),
			),
		);
	}
}

