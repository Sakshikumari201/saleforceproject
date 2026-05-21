/**
 * NotificationService.cls
 * Handles all email and platform alert notifications for the SOC platform.
 */
public with sharing class NotificationService {

    private static final String FROM_EMAIL = 'soc-alerts@yourdomain.com';
    private static final String SENDER_NAME = 'Cyber Threat SOC';

    /**
     * Sends an email alert when a new incident is created.
     */
    @AuraEnabled
    public static void sendIncidentAlert(Id incidentId) {
        Incident__c inc = fetchIncident(incidentId);
        if (inc == null || inc.Assigned_Analyst__c == null) return;

        String subject = '[SOC ALERT] New ' + inc.Severity__c + ' Incident: ' + inc.Name;
        String body    = buildIncidentEmailBody(inc, 'NEW INCIDENT CREATED');

        sendEmail(inc.Assigned_Analyst__r.Email, subject, body);
    }

    /**
     * Sends an escalation alert email to the assigned analyst.
     */
    @AuraEnabled
    public static void sendEscalationAlert(Id incidentId) {
        Incident__c inc = fetchIncident(incidentId);
        if (inc == null || inc.Assigned_Analyst__c == null) return;

        String subject = '[SOC ESCALATION] ⚠ Incident Escalated: ' + inc.Name;
        String body    = buildIncidentEmailBody(inc, 'INCIDENT ESCALATED - IMMEDIATE ACTION REQUIRED');

        sendEmail(inc.Assigned_Analyst__r.Email, subject, body);
    }

    /**
     * Sends a resolution confirmation email when an incident is closed.
     */
    @AuraEnabled
    public static void sendResolutionNotification(Id incidentId) {
        Incident__c inc = fetchIncident(incidentId);
        if (inc == null || inc.Assigned_Analyst__c == null) return;

        String subject = '[SOC] ✓ Incident Resolved: ' + inc.Name;
        String body    = buildIncidentEmailBody(inc, 'INCIDENT RESOLVED');

        sendEmail(inc.Assigned_Analyst__r.Email, subject, body);
    }

    /**
     * Called by IncidentController when status changes.
     */
    public static void sendStatusChangeAlert(Id incidentId, String oldStatus, String newStatus) {
        if (newStatus == 'Escalated') {
            sendEscalationAlert(incidentId);
        } else if (newStatus == 'Resolved' || newStatus == 'Closed') {
            sendResolutionNotification(incidentId);
        }
    }

    /**
     * Sends a critical incident alert to all SOC admin users.
     */
    public static void sendCriticalIncidentBroadcast(Id incidentId) {
        Incident__c inc = fetchIncident(incidentId);
        if (inc == null) return;

        List<User> socAdmins = [
            SELECT Id, Email FROM User
            WHERE IsActive = true
              AND Profile.Name IN ('System Administrator', 'SOC Administrator')
            LIMIT 50
        ];

        String subject = '[SOC CRITICAL] 🚨 Critical Incident Detected: ' + inc.Name;
        String body    = buildIncidentEmailBody(inc, 'CRITICAL INCIDENT - ALL HANDS ALERT');

        List<String> adminEmails = new List<String>();
        for (User u : socAdmins) {
            adminEmails.add(u.Email);
        }

        if (!adminEmails.isEmpty()) {
            sendBulkEmail(adminEmails, subject, body);
        }
    }

    // ─── Private helpers ────────────────────────────────────────────────────

    private static Incident__c fetchIncident(Id incidentId) {
        List<Incident__c> records = [
            SELECT Id, Name, Severity__c, Status__c, Incident_Type__c,
                   Incident_Date__c, Threat_Score__c, Source_IP__c,
                   Assigned_Analyst__c, Assigned_Analyst__r.Email,
                   Assigned_Analyst__r.Name, Description__c
            FROM Incident__c
            WHERE Id = :incidentId
            LIMIT 1
        ];
        return records.isEmpty() ? null : records[0];
    }

    private static String buildIncidentEmailBody(Incident__c inc, String alertType) {
        return '=== ' + alertType + ' ===\n\n'
            + 'Incident Name  : ' + inc.Name + '\n'
            + 'Severity       : ' + inc.Severity__c + '\n'
            + 'Status         : ' + inc.Status__c + '\n'
            + 'Type           : ' + inc.Incident_Type__c + '\n'
            + 'Source IP      : ' + (String.isNotBlank(inc.Source_IP__c) ? inc.Source_IP__c : 'N/A') + '\n'
            + 'Threat Score   : ' + inc.Threat_Score__c + ' / 100\n'
            + 'Incident Date  : ' + inc.Incident_Date__c.format() + '\n'
            + 'Analyst        : ' + (inc.Assigned_Analyst__r != null ? inc.Assigned_Analyst__r.Name : 'Unassigned') + '\n\n'
            + 'Description    :\n' + (String.isNotBlank(inc.Description__c) ? inc.Description__c : 'No description provided.') + '\n\n'
            + '─────────────────────────────────────\n'
            + 'This is an automated alert from Cyber Threat SOC.\n'
            + 'Do not reply to this email.';
    }

    private static void sendEmail(String toAddress, String subject, String body) {
        if (String.isBlank(toAddress)) return;
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new List<String>{ toAddress });
        email.setSubject(subject);
        email.setPlainTextBody(body);
        email.setSenderDisplayName(SENDER_NAME);
        try {
            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email });
        } catch (Exception ex) {
            System.debug('NotificationService.sendEmail ERROR: ' + ex.getMessage());
        }
    }

    private static void sendBulkEmail(List<String> toAddresses, String subject, String body) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        for (String addr : toAddresses) {
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new List<String>{ addr });
            email.setSubject(subject);
            email.setPlainTextBody(body);
            email.setSenderDisplayName(SENDER_NAME);
            emails.add(email);
        }
        if (!emails.isEmpty()) {
            try {
                Messaging.sendEmail(emails);
            } catch (Exception ex) {
                System.debug('NotificationService.sendBulkEmail ERROR: ' + ex.getMessage());
            }
        }
    }
}
