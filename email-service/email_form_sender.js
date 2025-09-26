require('dotenv').config();
const nodemailer = require('nodemailer');
const express = require('express');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 3001;

console.log("PM2 Logging is working... [timestamp: " + new Date().toISOString() + "]");

console.log("🔍 EMAIL_USER:", process.env.EMAIL_USER ? "✅ Loaded" : "❌ Missing");
console.log("🔍 EMAIL_PASSWORD:", process.env.EMAIL_PASSWORD ? "✅ Loaded" : "❌ Missing");

const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: process.env.EMAIL_USER,
    pass: process.env.EMAIL_PASSWORD
  }
});

transporter.verify(function(error, success) {
  if (error) {
    console.log("❌ Email transporter error:", error);
  } else {
    console.log("✅ Email server is ready to take our messages");
  }
});

// Middleware
app.use(cors());
app.use(express.json());

// Simple email logging (console only for now)
function logEmail(type, recipient, status, messageId, error = null) {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] Email ${type} to ${recipient} - ${status}`);
  if (error) {
    console.error(`Error: ${error}`);
  }
}

// Send donor registration email
async function sendDonorRegistrationEmail(donorData) {
  const mailOptions = {
    from: process.env.EMAIL_USER,
    to: donorData.email,
    subject: 'Blood Donor Registration Confirmation - Tabib',
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h2 style="color: #0B7285;">Thank you for registering as a Blood Donor!</h2>
        <p>Dear ${donorData.name},</p>
        <p>Your blood donor registration has been received and is currently under review.</p>
        
        <div style="background-color: #f8f9fa; padding: 20px; border-radius: 8px; margin: 20px 0;">
          <h3>Registration Details:</h3>
          <ul>
            <li><strong>Name:</strong> ${donorData.name}</li>
            <li><strong>Blood Group:</strong> ${donorData.bloodGroup}</li>
            <li><strong>Age:</strong> ${donorData.age}</li>
            <li><strong>City:</strong> ${donorData.city}</li>
            <li><strong>Availability Date:</strong> ${donorData.availabilityDate}</li>
            <li><strong>Time:</strong> ${donorData.time}</li>
          </ul>
        </div>
        
        <p>We will notify you via email once your registration has been approved by our admin team.</p>
        <p>Thank you for your commitment to saving lives!</p>
        <br>
        <p>Best regards,<br>The Tabib Team</p>
      </div>
    `
  };

  try {
    const result = await transporter.sendMail(mailOptions);
    logEmail('donor_registration', donorData.email, 'success', result.messageId);
    console.log('✅ Donor registration email sent successfully');
    return result;
  } catch (error) {
    logEmail('donor_registration', donorData.email, 'error', null, error.message);
    console.error('❌ Error sending donor registration email:', error);
    throw error;
  }
}

// Send donor approval/rejection email
async function sendDonorStatusUpdateEmail(donorData, status) {
  const subject = status === 'approved' 
    ? 'Blood Donor Registration Approved - Tabib'
    : 'Blood Donor Registration Update - Tabib';
  
  const statusMessage = status === 'approved'
    ? 'Congratulations! Your blood donor registration has been approved.'
    : 'Your blood donor registration requires additional review.';

  const mailOptions = {
    from: process.env.EMAIL_USER,
    to: donorData.email,
    subject: subject,
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h2 style="color: ${status === 'approved' ? '#28a745' : '#dc3545'};">${statusMessage}</h2>
        <p>Dear ${donorData.name},</p>
        
        <div style="background-color: #f8f9fa; padding: 20px; border-radius: 8px; margin: 20px 0;">
          <h3>Registration Details:</h3>
          <ul>
            <li><strong>Name:</strong> ${donorData.name}</li>
            <li><strong>Blood Group:</strong> ${donorData.bloodGroup}</li>
            <li><strong>Status:</strong> <span style="color: ${status === 'approved' ? '#28a745' : '#dc3545'}; font-weight: bold;">${status.toUpperCase()}</span></li>
          </ul>
        </div>
        
        ${status === 'approved' ? `
          <p>You are now an active blood donor in our system. Patients in need will be able to contact you for blood donations.</p>
          <p>Please ensure you maintain your availability and contact information up to date.</p>
        ` : `
          <p>If you have any questions about this decision, please contact our support team.</p>
        `}
        
        <p>Thank you for your commitment to saving lives!</p>
        <br>
        <p>Best regards,<br>The Tabib Team</p>
      </div>
    `
  };

  try {
    const result = await transporter.sendMail(mailOptions);
    logEmail('donor_status_update', donorData.email, 'success', result.messageId);
    console.log('✅ Donor status update email sent successfully');
    return result;
  } catch (error) {
    logEmail('donor_status_update', donorData.email, 'error', null, error.message);
    console.error('❌ Error sending donor status update email:', error);
    throw error;
  }
}

// Send blood request email
async function sendBloodRequestEmail(requestData) {
  const mailOptions = {
    from: process.env.EMAIL_USER,
    to: requestData.email,
    subject: 'Blood Request Received - Tabib',
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h2 style="color: #0B7285;">Blood Request Received</h2>
        <p>Dear ${requestData.name},</p>
        <p>Your blood request has been received and is currently being processed.</p>
        
        <div style="background-color: #f8f9fa; padding: 20px; border-radius: 8px; margin: 20px 0;">
          <h3>Request Details:</h3>
          <ul>
            <li><strong>Name:</strong> ${requestData.name}</li>
            <li><strong>Blood Group:</strong> ${requestData.bloodGroup}</li>
            <li><strong>Amount Required:</strong> ${requestData.amount} liters</li>
            <li><strong>City:</strong> ${requestData.city}</li>
          </ul>
        </div>
        
        <p>We will notify you via email once your request has been approved and donors are available.</p>
        <p>Thank you for using Tabib!</p>
        <br>
        <p>Best regards,<br>The Tabib Team</p>
      </div>
    `
  };

  try {
    const result = await transporter.sendMail(mailOptions);
    logEmail('blood_request', requestData.email, 'success', result.messageId);
    console.log('✅ Blood request email sent successfully');
    return result;
  } catch (error) {
    logEmail('blood_request', requestData.email, 'error', null, error.message);
    console.error('❌ Error sending blood request email:', error);
    throw error;
  }
}

// API Endpoints
app.get('/health', (req, res) => {
  res.json({ 
    status: 'healthy', 
    service: 'tabib-email-sender',
    timestamp: new Date().toISOString(),
    emailConfigured: !!(process.env.EMAIL_USER && process.env.EMAIL_PASSWORD)
  });
});

// Send donor registration email
app.post('/send-donor-registration', async (req, res) => {
  try {
    const { donorData } = req.body;
    
    if (!donorData || !donorData.email) {
      return res.status(400).json({ error: 'Missing donor data or email' });
    }
    
    console.log('📧 Sending donor registration email to:', donorData.email);
    const result = await sendDonorRegistrationEmail(donorData);
    res.json({ success: true, messageId: result.messageId });
  } catch (error) {
    console.error('❌ API Error:', error.message);
    res.status(500).json({ error: error.message });
  }
});

// Send donor status update email
app.post('/send-donor-status-update', async (req, res) => {
  try {
    const { donorData, status } = req.body;
    
    if (!donorData || !donorData.email || !status) {
      return res.status(400).json({ error: 'Missing donor data, email, or status' });
    }
    
    console.log('📧 Sending donor status update email to:', donorData.email, 'Status:', status);
    const result = await sendDonorStatusUpdateEmail(donorData, status);
    res.json({ success: true, messageId: result.messageId });
  } catch (error) {
    console.error('❌ API Error:', error.message);
    res.status(500).json({ error: error.message });
  }
});

// Send blood request email
app.post('/send-blood-request', async (req, res) => {
  try {
    const { requestData } = req.body;
    
    if (!requestData || !requestData.email) {
      return res.status(400).json({ error: 'Missing request data or email' });
    }
    
    console.log('📧 Sending blood request email to:', requestData.email);
    const result = await sendBloodRequestEmail(requestData);
    res.json({ success: true, messageId: result.messageId });
  } catch (error) {
    console.error('❌ API Error:', error.message);
    res.status(500).json({ error: error.message });
  }
});

// Test endpoint with more debug info
app.post('/test-email', async (req, res) => {
  try {
    const { email } = req.body;
    
    if (!email) {
      return res.status(400).json({ error: 'Missing email address' });
    }

    console.log('🧪 Testing email to:', email);
    console.log('🧪 From email:', process.env.EMAIL_USER);
    
    const testMailOptions = {
      from: process.env.EMAIL_USER,
      to: email,
      subject: 'Test Email - Tabib Email Service',
      html: `
        <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
          <h2 style="color: #0B7285;">Test Email</h2>
          <p>This is a test email from the Tabib email service.</p>
          <p>If you received this, the email service is working correctly!</p>
          <br>
          <p>Best regards,<br>The Tabib Team</p>
        </div>
      `
    };

    const result = await transporter.sendMail(testMailOptions);
    console.log('✅ Test email sent successfully to:', email);
    console.log('✅ Message ID:', result.messageId);
    res.json({ success: true, messageId: result.messageId });
  } catch (error) {
    console.error('❌ Test email error:', error.message);
    console.error('❌ Full error:', error);
    res.status(500).json({ error: error.message });
  }
});

// Start server
app.listen(PORT, () => {
  console.log(`🚀 Email sender running on port ${PORT}`);
  console.log(`📧 Health check: http://localhost:${PORT}/health`);
  console.log(`📧 Test email: POST http://localhost:${PORT}/test-email`);
  console.log(`📧 Donor registration: POST http://localhost:${PORT}/send-donor-registration`);
  console.log(`📧 Status update: POST http://localhost:${PORT}/send-donor-status-update`);
  console.log(`📧 Blood request: POST http://localhost:${PORT}/send-blood-request`);
  
  // Signal PM2 that the app is ready
  if (process.send) {
    process.send('ready');
  }
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('SIGTERM received, shutting down gracefully');
  process.exit(0);
});

process.on('SIGINT', () => {
  console.log('SIGINT received, shutting down gracefully');
  process.exit(0);
});

module.exports = {
  sendDonorRegistrationEmail,
  sendDonorStatusUpdateEmail,
  sendBloodRequestEmail
};