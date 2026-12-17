String orderStatusLabel(String status) {
  return switch (status) {
    'held' => 'Held',
    'new' => 'New',
    'preparing' => 'Preparing',
    'ready' => 'Ready',
    'completed' => 'Completed',
    'cancelled' => 'Cancelled',
    _ => status,
  };
}

String orderTypeLabel(String orderType) {
  return switch (orderType) {
    'dine_in' => 'Dine-in',
    'takeaway' => 'Takeaway',
    _ => orderType,
  };
}

String paymentMethodLabel(String method) {
  return switch (method) {
    'cash' => 'Cash',
    'card' => 'Card',
    'qr' => 'QR',
    'split' => 'Split',
    _ => method,
  };
}
