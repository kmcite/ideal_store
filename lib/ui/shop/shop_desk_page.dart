enum ShopDeskPage {
  salesLedger('Sales', 'Sales'),
  clientRegister('People', 'People'),
  stockLedger('Inventory', 'Stock'),
  bulkDock('Bulk intake', 'Bulk');

  const ShopDeskPage(this.title, this.tabLabel);

  final String title;
  final String tabLabel;
}
