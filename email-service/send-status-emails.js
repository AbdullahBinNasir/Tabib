const admin = require('firebase-admin');
const nodemailer = require('nodemailer');
const serviceAccount = require('./config/firebase-service-account.json');

// Initialize Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

// Email service configurations
const emailServices = [
  {
    name: 'Primary Service',
    transporter: nodemailer.createTransport({
      host: 'mail.datasaver.online',
      port: 465,
      secure: true,
      auth: {
        user: 'tabib@datasaver.online',
        pass: 'Zainab1rashid'
      }
    })
  },
  {
    name: 'Backup Service 1',
    transporter: nodemailer.createTransport({
      host: 'smtp.gmail.com',
      port: 587,
      secure: false,
      auth: {
        user: 'tabibvision@gmail.com',
        pass: 'eqmu shka pvou udul'
      }
    })
  },
  {
    name: 'Backup Service 2',
    transporter: nodemailer.createTransport({
      host: 'smtp.yahoo.com',
      port: 587,
      secure: false,
      auth: {
        user: 'your-backup-email@yahoo.com',
        pass: 'your-app-password'
      }
    })
  }
];

// Test all transporters on startup
emailServices.forEach((service, index) => {
  service.transporter.verify((error, success) => {
    if (error) {
      console.error(`❌ Email transporter ${index + 1} (${service.name}) verification failed:`, error);
    } else {
      console.log(`✅ Email transporter ${index + 1} (${service.name}) is ready to send emails`);
    }
  });
});

// Function to send email with fallback services
async function sendEmailWithFallback(mailOptions) {
  for (let i = 0; i < emailServices.length; i++) {
    const service = emailServices[i];
    try {
      console.log(`📤 Attempting to send email using ${service.name}...`);
      
      const result = await new Promise((resolve, reject) => {
        service.transporter.sendMail(mailOptions, (error, info) => {
          if (error) {
            reject(error);
          } else {
            resolve(info);
          }
        });
      });
      
      console.log(`✅ Email sent successfully using ${service.name}!`);
      console.log('✅ Message ID:', result.messageId);
      console.log('✅ Response:', result.response);
      return result;
      
    } catch (error) {
      console.error(`❌ Error sending email using ${service.name}:`, error);
      
      // Check if it's a daily limit error
      const isDailyLimitError = error.response && 
        (error.response.includes('daily limit') || 
         error.response.includes('quota exceeded') ||
         error.response.includes('rate limit') ||
         error.code === 550);
      
      if (isDailyLimitError) {
        console.log(`⚠️ Daily limit reached for ${service.name}, trying next service...`);
        if (i < emailServices.length - 1) {
          continue;
        } else {
          console.error('❌ All email services have reached their daily limits!');
          throw new Error('All email services have reached their daily limits');
        }
      } else {
        console.log(`⚠️ Service error for ${service.name}, trying next service...`);
        if (i < emailServices.length - 1) {
          continue;
        } else {
          console.error('❌ All email services failed!');
          throw error;
        }
      }
    }
  }
}

// Single source of truth for order states
const orderStatusCache = {};
let isInitialLoad = true; // Track if this is the first load
let listenerStartTime = Date.now(); // Track when the listener started

const db = admin.firestore();
const ordersRef = db.collection('orders');

// Initialize cache on startup
async function initializeOrderStates() {
  try {
    console.log('🔄 Initializing order states cache...');
    const snapshot = await ordersRef.get();
    let loadedCount = 0;
    
    snapshot.forEach(doc => {
      const data = doc.data();
      orderStatusCache[doc.id] = data.status;
      loadedCount++;
    });
    
    console.log(`✅ Loaded ${loadedCount} existing orders into cache`);
    isInitialLoad = false; // Mark initial load as complete
    
  } catch (error) {
    console.error('❌ Error initializing order states:', error);
  }
}

// Initialize and then start listening
initializeOrderStates().then(() => {
  console.log('🎧 Starting Firestore listener...');
  
  // Listen to Firestore order changes
  ordersRef.onSnapshot(snapshot => {
    console.log(`📊 Firestore snapshot received with ${snapshot.docChanges().length} changes`);

    snapshot.docChanges().forEach(change => {
      const orderId = change.doc.id;
      const orderData = change.doc.data();
      const userEmail = orderData.email;

      console.log(`🔄 Processing change type: ${change.type} for order: ${orderId}`);
      console.log(`📧 User email: ${userEmail}`);

      if (change.type === 'added') {
        console.log(`➕ Order detected as 'added': ${orderId}`);
        
        // Check if this is truly a new order (created after listener started)
        const orderTimestamp = orderData.timestamp;
        let isNewOrder = false;
        
        if (orderTimestamp) {
          // If order has timestamp, check if it was created after listener started
          const orderTime = orderTimestamp.toDate ? orderTimestamp.toDate().getTime() : 
                           (typeof orderTimestamp === 'number' ? orderTimestamp : Date.parse(orderTimestamp));
          console.log(`🕐 Order time: ${new Date(orderTime).toLocaleString()}`);
          console.log(`🕐 Listener started: ${new Date(listenerStartTime).toLocaleString()}`);
          console.log(`🕐 Time difference: ${orderTime - listenerStartTime}ms`);
          isNewOrder = orderTime > (listenerStartTime - 5000); // 5 second buffer for safety
        } else {
          // If no timestamp, consider it new only if it wasn't in our initial cache
          isNewOrder = !orderStatusCache.hasOwnProperty(orderId);
          console.log(`📋 No timestamp found, checking cache. Order in cache: ${orderStatusCache.hasOwnProperty(orderId)}`);
        }
        
        console.log(`🔍 Is this a new order? ${isNewOrder}`);
        
        if (isNewOrder) {
          console.log(`🆕 This is a genuinely NEW order - sending confirmation email`);
          
          // Store initial state
          orderStatusCache[orderId] = orderData.status;

          // Send order placed email
          if (userEmail) {
            console.log(`📤 Sending order confirmation email to: ${userEmail}`);
            sendOrderPlacedEmail(userEmail, orderData, orderId);
          } else {
            console.error(`❌ No user email found for order: ${orderId}`);
          }

          // If the new order already has a status other than initial, send status email too
          if (orderData.status && !['pending', 'processing'].includes(orderData.status.toLowerCase())) {
            console.log(`📤 Sending additional status email for status: ${orderData.status}`);
            setTimeout(() => {
              sendOrderStatusEmail(userEmail, orderData.status, orderData, orderId);
            }, 2000);
          }
        } else {
          console.log(`📋 This is an EXISTING order from initial load - skipping confirmation email`);
          // Still update cache for existing orders
          orderStatusCache[orderId] = orderData.status;
        }
      }

      if (change.type === 'modified') {
        const beforeStatus = orderStatusCache[orderId];
        const afterStatus = orderData.status;

        console.log(`🔄 Order modified: ${orderId}`);
        console.log(`📊 Status change: ${beforeStatus} → ${afterStatus}`);

        // Check if status actually changed
        if (beforeStatus !== afterStatus) {
          console.log(`📤 Status changed, sending email to: ${userEmail}`);

          if (userEmail) {
            sendOrderStatusEmail(userEmail, afterStatus, orderData, orderId);
            // Update cache after sending email
            orderStatusCache[orderId] = afterStatus;
          } else {
            console.error(`❌ No user email found for order: ${orderId}`);
          }
        } else {
          console.log(`ℹ️ Status unchanged, no email sent`);
        }
      }

      if (change.type === 'removed') {
        console.log(`🗑️ Order removed: ${orderId}`);
        delete orderStatusCache[orderId];
      }
    });

  }, error => {
    console.error('❌ Firestore listener error:', error);
    // Try to reconnect after a delay
    setTimeout(() => {
      console.log('🔄 Attempting to reconnect...');
      listenerStartTime = Date.now(); // Reset listener start time
      initializeOrderStates();
    }, 5000);
  });
});

// Helper to filter out confidential fields and format order details (without images)
function formatOrderDetails(order) {
  const confidentialKeywords = ['password', 'payment', 'card', 'token', 'secret', 'auth'];
  const excludedFields = ['status', 'userid', 'timestamp', 'total'];
  const imageFields = ['image', 'imageurl', 'img', 'photo', 'picture', 'thumbnail', 'pic'];

  const fieldLabels = {
    'name': 'Customer Name',
    'email': 'Email Address',
    'phone': 'Phone Number',
    'address': 'Delivery Address',
    'items': 'Ordered Items',
    'medicines': 'Medicines',
    'products': 'Products',
    'quantity': 'Quantity',
    'price': 'Price',
    'notes': 'Special Instructions',
    'prescription': 'Prescription',
    'deliveryType': 'Delivery Type',
    'paymentMethod': 'Payment Method'
  };

  let html = '<div style="background: linear-gradient(135deg, #f8f9fa 0%, #e9ecef 100%); border-radius: 12px; padding: 20px; margin: 15px 0;">';

  for (const key in order) {
    if (!order.hasOwnProperty(key)) continue;
    const lowerKey = key.toLowerCase();

    if (confidentialKeywords.some(conf => lowerKey.includes(conf))) continue;
    if (excludedFields.some(excluded => lowerKey === excluded)) continue;
    if (imageFields.some(imgField => lowerKey.includes(imgField))) continue;

    const value = order[key];
    const displayLabel = fieldLabels[key] || key.charAt(0).toUpperCase() + key.slice(1);

    if (Array.isArray(value)) {
      html += `
        <div style="margin-bottom: 20px; background: white; border-radius: 8px; padding: 15px; box-shadow: 0 2px 4px rgba(0,0,0,0.1);">
          <h4 style="margin: 0 0 12px 0; color: #0B7285; font-size: 16px; border-bottom: 2px solid #0B7285; padding-bottom: 8px;">${displayLabel}</h4>
          <div style="display: grid; gap: 12px;">`;

      value.forEach((item, idx) => {
        if (typeof item === 'object' && item !== null) {
          html += `
            <div style="background: #f8f9fa; border-radius: 6px; padding: 12px; border-left: 4px solid #0B7285;">
              <h5 style="margin: 0 0 8px 0; color: #495057; font-size: 14px;">Item ${idx + 1}</h5>
              <div style="display: grid; gap: 8px;">`;

          for (const subKey in item) {
            if (!item.hasOwnProperty(subKey)) continue;
            const subLowerKey = subKey.toLowerCase();
            
            if (confidentialKeywords.some(conf => subLowerKey.includes(conf))) continue;
            if (imageFields.some(imgField => subLowerKey.includes(imgField))) continue;

            const subDisplayLabel = fieldLabels[subKey] || subKey.charAt(0).toUpperCase() + subKey.slice(1);

            html += `
              <div style="display: flex; align-items: center; gap: 10px;">
                <span style="color: #6c757d; font-weight: 500; min-width: 80px;">${subDisplayLabel}:</span>
                <span style="color: #212529; font-weight: 400;">${item[subKey]}</span>
              </div>`;
          }
          html += '</div></div>';
        } else {
          html += `
            <div style="background: #f8f9fa; border-radius: 6px; padding: 10px; color: #495057;">
              • ${item}
            </div>`;
        }
      });
      html += '</div></div>';

    } else if (typeof value === 'object' && value !== null) {
      html += `
        <div style="margin-bottom: 20px; background: white; border-radius: 8px; padding: 15px; box-shadow: 0 2px 4px rgba(0,0,0,0.1);">
          <h4 style="margin: 0 0 12px 0; color: #0B7285; font-size: 16px; border-bottom: 2px solid #0B7285; padding-bottom: 8px;">${displayLabel}</h4>
          <div style="display: grid; gap: 8px;">`;

      for (const subKey in value) {
        if (!value.hasOwnProperty(subKey)) continue;
        const subLowerKey = subKey.toLowerCase();
        
        if (confidentialKeywords.some(conf => subLowerKey.includes(conf))) continue;
        if (imageFields.some(imgField => subLowerKey.includes(imgField))) continue;

        const subDisplayLabel = fieldLabels[subKey] || subKey.charAt(0).toUpperCase() + subKey.slice(1);

        html += `
          <div style="display: flex; align-items: center; gap: 10px;">
            <span style="color: #6c757d; font-weight: 500; min-width: 120px;">${subDisplayLabel}:</span>
            <span style="color: #212529; font-weight: 400;">${value[subKey]}</span>
          </div>`;
      }
      html += '</div></div>';

    } else {
      html += `
        <div style="margin-bottom: 15px; background: white; border-radius: 8px; padding: 15px; box-shadow: 0 2px 4px rgba(0,0,0,0.1);">
          <div style="display: flex; align-items: center; gap: 15px;">
            <span style="color: #0B7285; font-weight: 600; min-width: 140px; font-size: 14px;">${displayLabel}:</span>
            <span style="color: #212529; font-weight: 400; font-size: 14px;">${value}</span>
          </div>
        </div>`;
    }
  }
  html += '</div>';
  return html;
}

async function sendOrderPlacedEmail(to, order, orderId) {
  console.log(`📧 sendOrderPlacedEmail called with:`);
  console.log(`   📧 To: ${to}`);
  console.log(`   🆔 Order ID: ${orderId}`);
  console.log(`   💰 Total: ${order.total}`);

  const mailOptions = {
    from: 'tabib@datasaver.online',
    to: to,
    subject: '✅ Order Confirmation - Tabib Pharmacy',
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #ddd; border-radius: 10px;">
        <div style="text-align: center; margin-bottom: 20px;">
          <h1 style="color: #0B7285; margin: 0;">Tabib Pharmacy</h1>
          <h2 style="color: #28a745; margin: 10px 0;">Order Placed Successfully! ✅</h2>
        </div>
        
        <p>Dear <strong>${order.name || 'Customer'}</strong>,</p>
        <p>Thank you for your order! We've received your order and it's being processed.</p>
        
        <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin: 20px 0;">
          <h3 style="margin-top: 0; color: #0B7285;">Order Details:</h3>
          <p><strong>Order ID:</strong> ${orderId}</p>
          <p><strong>Total Amount:</strong> ₹${order.total}</p>
          <p><strong>Status:</strong> <span style="color: #0B7285;">${order.status || 'Processing'}</span></p>
        </div>
        <div style="background: #e9ecef; padding: 15px; border-radius: 5px; margin: 20px 0;">
          <h3 style="margin-top: 0; color: #0B7285;">Complete Order Details:</h3>
          ${formatOrderDetails(order)}
        </div>
        
        <p>You'll receive email updates as your order progresses.</p>
        <p>Thank you for choosing <strong>Tabib Pharmacy</strong>!</p>
        
        <hr style="margin: 20px 0; border: none; border-top: 1px solid #ddd;">
        <p style="font-size: 12px; color: #666; text-align: center;">
          This is an automated message. Please do not reply to this email.
        </p>
      </div>
    `
  };

  try {
    await sendEmailWithFallback(mailOptions);
  } catch (error) {
    console.error('❌ All email services failed for order confirmation:', error);
  }
}

async function sendOrderStatusEmail(to, status, order, orderId) {
  console.log(`📧 sendOrderStatusEmail called with:`);
  console.log(`   📧 To: ${to}`);
  console.log(`   📊 Status: ${status}`);
  console.log(`   🆔 Order ID: ${orderId}`);

  if (!to) {
    console.error('❌ Cannot send email: recipient email is missing');
    return;
  }

  if (!status) {
    console.error('❌ Cannot send email: status is missing');
    return;
  }

  const statusConfig = {
    'pending': { emoji: '⏳', color: '#ffc107', message: 'Your order is pending confirmation' },
    'confirmed': { emoji: '✅', color: '#28a745', message: 'Your order has been confirmed' },
    'in processing': { emoji: '🔄', color: '#17a2b8', message: 'Your order is being processed' },
    'processing': { emoji: '🔄', color: '#17a2b8', message: 'Your order is being processed' },
    'preparing': { emoji: '👨‍⚕️', color: '#fd7e14', message: 'Your order is being prepared by our pharmacist' },
    'ready': { emoji: '📦', color: '#20c997', message: 'Your order is ready for pickup/delivery' },
    'out for delivery': { emoji: '🚚', color: '#6f42c1', message: 'Your order is out for delivery' },
    'delivered': { emoji: '🎉', color: '#28a745', message: 'Your order has been delivered successfully' },
    'cancelled': { emoji: '❌', color: '#dc3545', message: 'Your order has been cancelled' }
  };

  const config = statusConfig[status.toLowerCase()] || {
    emoji: '📋',
    color: '#6c757d',
    message: `Your order status has been updated to: ${status}`
  };

  const mailOptions = {
    from: 'tabib@datasaver.online',
    to: to,
    subject: `${config.emoji} Order Update: ${status} - Tabib Pharmacy`,
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #ddd; border-radius: 10px;">
        <div style="text-align: center; margin-bottom: 20px;">
          <h1 style="color: #0B7285; margin: 0;">Tabib Pharmacy</h1>
          <h2 style="color: ${config.color}; margin: 10px 0;">${config.emoji} Order Status Update</h2>
        </div>
        
        <p>Dear <strong>${order.name || 'Customer'}</strong>,</p>
        <p>${config.message}</p>
        
        <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin: 20px 0;">
          <h3 style="margin-top: 0; color: #0B7285;">Order Details:</h3>
          <p><strong>Order ID:</strong> ${orderId}</p>
          <p><strong>Total Amount:</strong> ₹${order.total}</p>
          <p><strong>Current Status:</strong> <span style="color: ${config.color}; font-weight: bold;">${status}</span></p>
          <p><strong>Updated:</strong> ${new Date().toLocaleString()}</p>
        </div>
        <div style="background: #e9ecef; padding: 15px; border-radius: 5px; margin: 20px 0;">
          <h3 style="margin-top: 0; color: #0B7285;">Complete Order Details:</h3>
          ${formatOrderDetails(order)}
        </div>
        
        <p>Thank you for choosing <strong>Tabib Pharmacy</strong>!</p>
        
        <hr style="margin: 20px 0; border: none; border-top: 1px solid #ddd;">
        <p style="font-size: 12px; color: #666; text-align: center;">
          This is an automated message. Please do not reply to this email.
        </p>
      </div>
    `
  };

  try {
    await sendEmailWithFallback(mailOptions);
    console.log('✅ Email details:', {
      to: to,
      status: status,
      orderId: orderId
    });
  } catch (error) {
    console.error('❌ All email services failed for status update:', error);
  }
}

// Cleanup memory periodically
setInterval(() => {
  console.log(`🧹 Memory cleanup: ${Object.keys(orderStatusCache).length} orders being tracked`);
}, 24 * 60 * 60 * 1000);

// Process management
process.on('SIGINT', () => {
  console.log('Shutting down email service...');
  process.exit(0);
});

process.on('uncaughtException', (error) => {
  console.error('Uncaught Exception:', error);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection:', reason);
});