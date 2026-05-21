/**
 * IncidentTriggerHandler.cls
 * Handler class for IncidentTrigger. Separates trigger logic from trigger file.
 */
public with sharing class IncidentTriggerHandler {

    // List of analyst user IDs for round-robin assignment (populated from custom metadata or a query)
    private static List<Id> analystIds {
        get {
            if (analystIds == null) {
                analystIds = new List<Id>();
                for (User u : [
                    SELECT Id FROM User
                    WHERE IsActive = true
                      AND Profile.UserLicense.Name = 'Salesforce'
                    ORDER BY Name
                    LIMIT 10
                ]) {
                    analystIds.add(u.Id);
                }
            }
            return analystIds;
        }
        set;
    }

    // Round-robin counter stored in a static variable per transaction
    private static Integer analystIndex = 0;

    // ─── Before Insert ────────────────────────────────────────────────────────

    public static void beforeInsert(List<Incident__c> newList) {
        for (Incident__c inc : newList) {
            // Set default status
            if (String.isBlank(inc.Status__c)) {
                inc.Status__c = 'New';
            }

            // Set incident date if not provided
            if (inc.Incident_Date__c == null) {
                inc.Incident_Date__c = Datetime.now();
            }

            // Auto-assign analyst via round-robin if none assigned
            if (inc.Assigned_Analyst__c == null && !analystIds.isEmpty()) {
                inc.Assigned_Analyst__c = analystIds[Math.mod(analystIndex, analystIds.size())];
                analystIndex++;
            }

            // AI threat score calculation
            if (inc.Threat_Score__c == null) {
                inc.Threat_Score__c = ThreatAnalysisService.calculateThreatScore(
                    inc.Incident_Type__c,
                    inc.Severity__c,
                    inc.Source_IP__c
                );
            }

            // Auto-elevate severity for very high threat scores
            if (inc.Threat_Score__c != null && inc.Threat_Score__c >= 90 && inc.Severity__c != 'Critical') {
                inc.Severity__c = 'Critical';
            }
        }
    }

    // ─── Before Update ────────────────────────────────────────────────────────

    public static void beforeUpdate(List<Incident__c> newList, Map<Id, Incident__c> oldMap) {
        for (Incident__c inc : newList) {
            Incident__c old = oldMap.get(inc.Id);

            // Recalculate resolution time on resolve/close
            if ((inc.Status__c == 'Resolved' || inc.Status__c == 'Closed')
                && old.Status__c != inc.Status__c
                && inc.Resolution_Time__c == null) {
                Long diffMs = Datetime.now().getTime() - inc.Incident_Date__c.getTime();
                inc.Resolution_Time__c = diffMs / 3600000.0;
            }

            // Re-score if incident type changed
            if (inc.Incident_Type__c != old.Incident_Type__c) {
                inc.Threat_Score__c = ThreatAnalysisService.calculateThreatScore(
                    inc.Incident_Type__c,
                    inc.Severity__c,
                    inc.Source_IP__c
                );
            }
        }
    }

    // ─── After Insert ─────────────────────────────────────────────────────────

    public static void afterInsert(List<Incident__c> newList) {
        List<Id> criticalIds      = new List<Id>();
        List<Id> allNewIds        = new List<Id>();
        List<Threat_Log__c> logs  = new List<Threat_Log__c>();

        for (Incident__c inc : newList) {
            allNewIds.add(inc.Id);

            if (inc.Severity__c == 'Critical') {
                criticalIds.add(inc.Id);
            }

            // Create an initial Threat_Log entry for each new incident
            Threat_Log__c log = new Threat_Log__c();
            log.Incident__c      = inc.Id;
            log.Threat_Name__c   = 'Initial Detection – ' + (String.isNotBlank(inc.Incident_Type__c) ? inc.Incident_Type__c : 'Unknown');
            log.Threat_Type__c   = String.isNotBlank(inc.Incident_Type__c) ? inc.Incident_Type__c : 'Other';
            log.Threat_Level__c  = inc.Severity__c;
            log.Source_IP__c     = inc.Source_IP__c;
            log.Detection_Time__c = inc.Incident_Date__c;
            logs.add(log);
        }

        if (!logs.isEmpty()) {
            insert logs;
        }

        // Send email notifications (one per incident – avoid bulk email limits)
        for (Id incId : allNewIds) {
            NotificationService.sendIncidentAlert(incId);
        }

        // Broadcast critical incidents to all SOC admins
        for (Id incId : criticalIds) {
            NotificationService.sendCriticalIncidentBroadcast(incId);
        }
    }

    // ─── After Update ─────────────────────────────────────────────────────────

    public static void afterUpdate(List<Incident__c> newList, Map<Id, Incident__c> oldMap) {
        for (Incident__c inc : newList) {
            Incident__c old = oldMap.get(inc.Id);

            // Notify on escalation
            if (inc.Status__c == 'Escalated' && old.Status__c != 'Escalated') {
                NotificationService.sendEscalationAlert(inc.Id);
            }

            // Notify on resolution
            if ((inc.Status__c == 'Resolved' || inc.Status__c == 'Closed')
                && old.Status__c != inc.Status__c) {
                NotificationService.sendResolutionNotification(inc.Id);
            }
        }
    }
}
