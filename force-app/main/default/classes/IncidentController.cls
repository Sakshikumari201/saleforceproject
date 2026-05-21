/**
 * IncidentController.cls
 * Apex Controller for Incident__c operations exposed to Lightning Web Components.
 * Handles CRUD operations, analyst assignment, and incident queries.
 */
public with sharing class IncidentController {

    /**
     * Returns all incidents ordered by creation date descending.
     */
    @AuraEnabled(cacheable=true)
    public static List<Incident__c> getIncidents() {
        return [
            SELECT Id, Name, Severity__c, Status__c, Incident_Type__c,
                   Description__c, Assigned_Analyst__c, Assigned_Analyst__r.Name,
                   Incident_Date__c, Resolution_Time__c, Threat_Score__c,
                   Source_IP__c, Escalation_Reason__c, CreatedDate
            FROM Incident__c
            ORDER BY CreatedDate DESC
            LIMIT 500
        ];
    }

    /**
     * Returns a single incident by Id.
     */
    @AuraEnabled(cacheable=true)
    public static Incident__c getIncidentById(Id incidentId) {
        return [
            SELECT Id, Name, Severity__c, Status__c, Incident_Type__c,
                   Description__c, Assigned_Analyst__c, Assigned_Analyst__r.Name,
                   Incident_Date__c, Resolution_Time__c, Threat_Score__c,
                   Source_IP__c, Escalation_Reason__c, CreatedDate,
                   (SELECT Id, Name, Threat_Name__c, Threat_Type__c, Source_IP__c,
                           Destination_IP__c, Threat_Level__c, Detection_Time__c,
                           VirusTotal_Score__c, Is_Confirmed_Threat__c
                    FROM Threat_Logs__r ORDER BY Detection_Time__c DESC)
            FROM Incident__c
            WHERE Id = :incidentId
            LIMIT 1
        ];
    }

    /**
     * Creates a new incident record.
     */
    @AuraEnabled
    public static Incident__c createIncident(
        String incidentName,
        String severity,
        String incidentType,
        String description,
        String sourceIp,
        Id assignedAnalystId
    ) {
        Incident__c inc = new Incident__c();
        inc.Name             = incidentName;
        inc.Severity__c      = severity;
        inc.Incident_Type__c = incidentType;
        inc.Description__c   = description;
        inc.Source_IP__c     = sourceIp;
        inc.Status__c        = 'New';
        inc.Incident_Date__c = Datetime.now();

        if (assignedAnalystId != null) {
            inc.Assigned_Analyst__c = assignedAnalystId;
        }

        // Apply AI threat score before insert
        inc.Threat_Score__c = ThreatAnalysisService.calculateThreatScore(incidentType, severity, sourceIp);

        insert inc;
        return inc;
    }

    /**
     * Updates the status of an incident.
     */
    @AuraEnabled
    public static void updateIncidentStatus(Id incidentId, String newStatus, String escalationReason) {
        Incident__c inc = [SELECT Id, Status__c, Severity__c FROM Incident__c WHERE Id = :incidentId LIMIT 1];
        String oldStatus = inc.Status__c;
        inc.Status__c = newStatus;

        if (newStatus == 'Resolved' || newStatus == 'Closed') {
            Incident__c orig = [SELECT Incident_Date__c FROM Incident__c WHERE Id = :incidentId LIMIT 1];
            Long diffMs = Datetime.now().getTime() - orig.Incident_Date__c.getTime();
            inc.Resolution_Time__c = diffMs / 3600000.0;
        }
        if (String.isNotBlank(escalationReason)) {
            inc.Escalation_Reason__c = escalationReason;
        }

        update inc;

        // Send notification on status change
        NotificationService.sendStatusChangeAlert(incidentId, oldStatus, newStatus);
    }

    /**
     * Returns incidents assigned to the running user.
     */
    @AuraEnabled(cacheable=true)
    public static List<Incident__c> getIncidentsByAnalyst() {
        return [
            SELECT Id, Name, Severity__c, Status__c, Incident_Date__c, Threat_Score__c
            FROM Incident__c
            WHERE Assigned_Analyst__c = :UserInfo.getUserId()
            ORDER BY Incident_Date__c DESC
            LIMIT 100
        ];
    }

    /**
     * Returns count of open (non-Closed, non-Resolved) incidents.
     */
    @AuraEnabled(cacheable=true)
    public static Integer getOpenIncidentCount() {
        return [
            SELECT COUNT()
            FROM Incident__c
            WHERE Status__c NOT IN ('Resolved', 'Closed')
        ];
    }

    /**
     * Returns all critical incidents.
     */
    @AuraEnabled(cacheable=true)
    public static List<Incident__c> getCriticalIncidents() {
        return [
            SELECT Id, Name, Incident_Type__c, Status__c, Incident_Date__c,
                   Assigned_Analyst__r.Name, Threat_Score__c
            FROM Incident__c
            WHERE Severity__c = 'Critical'
              AND Status__c NOT IN ('Resolved', 'Closed')
            ORDER BY Incident_Date__c DESC
            LIMIT 50
        ];
    }

    /**
     * Returns list of active users who can be assigned as analysts.
     */
    @AuraEnabled(cacheable=true)
    public static List<User> getAvailableAnalysts() {
        return [
            SELECT Id, Name, Email, UserName
            FROM User
            WHERE IsActive = true
            ORDER BY Name
            LIMIT 200
        ];
    }
}
