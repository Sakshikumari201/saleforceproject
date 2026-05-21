/**
 * DashboardController.cls
 * Provides aggregated data for the SOC dashboard and analytics components.
 */
public with sharing class DashboardController {

    /**
     * Returns a summary map with key KPIs for the main dashboard.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getDashboardSummary() {
        Integer totalOpen     = 0;
        Integer totalCritical = 0;
        Integer totalResolved = 0;
        Integer totalEscalated= 0;

        for (AggregateResult ar : [
            SELECT Status__c status, COUNT(Id) cnt
            FROM Incident__c
            GROUP BY Status__c
        ]) {
            String s   = (String) ar.get('status');
            Integer c  = (Integer) ar.get('cnt');
            if (s == 'New' || s == 'In Progress') totalOpen      += c;
            if (s == 'Escalated')                  totalEscalated += c;
            if (s == 'Resolved' || s == 'Closed')  totalResolved  += c;
        }

        totalCritical = [SELECT COUNT() FROM Incident__c
                         WHERE Severity__c = 'Critical'
                           AND Status__c NOT IN ('Resolved','Closed')];

        Decimal avgResTime = 0;
        List<AggregateResult> avgResult = [
            SELECT AVG(Resolution_Time__c) avgTime
            FROM Incident__c
            WHERE Resolution_Time__c != null
        ];
        if (!avgResult.isEmpty() && avgResult[0].get('avgTime') != null) {
            avgResTime = ((Decimal) avgResult[0].get('avgTime')).setScale(2);
        }

        return new Map<String, Object>{
            'openIncidents'      => totalOpen,
            'criticalIncidents'  => totalCritical,
            'resolvedIncidents'  => totalResolved,
            'escalatedIncidents' => totalEscalated,
            'avgResolutionHours' => avgResTime
        };
    }

    /**
     * Returns incident counts grouped by status, for a pie chart.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getIncidentsByStatus() {
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        for (AggregateResult ar : [
            SELECT Status__c status, COUNT(Id) cnt
            FROM Incident__c
            GROUP BY Status__c
            ORDER BY COUNT(Id) DESC
        ]) {
            result.add(new Map<String, Object>{
                'label' => (String) ar.get('status'),
                'value' => (Integer) ar.get('cnt')
            });
        }
        return result;
    }

    /**
     * Returns incident counts grouped by severity.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getIncidentsBySeverity() {
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        for (AggregateResult ar : [
            SELECT Severity__c sev, COUNT(Id) cnt
            FROM Incident__c
            GROUP BY Severity__c
            ORDER BY COUNT(Id) DESC
        ]) {
            result.add(new Map<String, Object>{
                'label' => (String) ar.get('sev'),
                'value' => (Integer) ar.get('cnt')
            });
        }
        return result;
    }

    /**
     * Returns monthly incident counts for the last 6 months (trend chart).
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getMonthlyTrends() {
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        Date sixMonthsAgo = Date.today().addMonths(-6);

        for (AggregateResult ar : [
            SELECT CALENDAR_MONTH(Incident_Date__c) mon,
                   CALENDAR_YEAR(Incident_Date__c) yr,
                   COUNT(Id) cnt
            FROM Incident__c
            WHERE Incident_Date__c >= :sixMonthsAgo
            GROUP BY CALENDAR_MONTH(Incident_Date__c), CALENDAR_YEAR(Incident_Date__c)
            ORDER BY CALENDAR_YEAR(Incident_Date__c) ASC, CALENDAR_MONTH(Incident_Date__c) ASC
        ]) {
            result.add(new Map<String, Object>{
                'month' => (Integer) ar.get('mon'),
                'year'  => (Integer) ar.get('yr'),
                'label' => getMonthName((Integer) ar.get('mon')) + ' ' + ar.get('yr'),
                'value' => (Integer) ar.get('cnt')
            });
        }
        return result;
    }

    /**
     * Returns incidents grouped by incident type.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getIncidentsByType() {
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        for (AggregateResult ar : [
            SELECT Incident_Type__c itype, COUNT(Id) cnt
            FROM Incident__c
            GROUP BY Incident_Type__c
            ORDER BY COUNT(Id) DESC
        ]) {
            result.add(new Map<String, Object>{
                'label' => (String) ar.get('itype'),
                'value' => (Integer) ar.get('cnt')
            });
        }
        return result;
    }

    /**
     * Returns analyst performance - number of incidents assigned and resolved per analyst.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getAnalystPerformance() {
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        for (AggregateResult ar : [
            SELECT Assigned_Analyst__r.Name analystName,
                   COUNT(Id) totalAssigned,
                   AVG(Resolution_Time__c) avgTime
            FROM Incident__c
            WHERE Assigned_Analyst__c != null
            GROUP BY Assigned_Analyst__r.Name
            ORDER BY COUNT(Id) DESC
            LIMIT 10
        ]) {
            result.add(new Map<String, Object>{
                'analystName'    => (String) ar.get('analystName'),
                'totalAssigned'  => (Integer) ar.get('totalAssigned'),
                'avgResolutionTime' => ar.get('avgTime') != null
                    ? ((Decimal) ar.get('avgTime')).setScale(2)
                    : 0
            });
        }
        return result;
    }

    /**
     * Returns recent 5 critical incidents for the notification panel.
     */
    @AuraEnabled(cacheable=true)
    public static List<Incident__c> getCriticalIncidents() {
        return [
            SELECT Id, Name, Severity__c, Status__c, Incident_Type__c,
                   Incident_Date__c, Assigned_Analyst__r.Name, Threat_Score__c
            FROM Incident__c
            WHERE Severity__c = 'Critical'
              AND Status__c NOT IN ('Resolved', 'Closed')
            ORDER BY Incident_Date__c DESC
            LIMIT 5
        ];
    }

    // ─── Helper ─────────────────────────────────────────────────────────────
    private static String getMonthName(Integer m) {
        String[] months = new String[]{
            'Jan','Feb','Mar','Apr','May','Jun',
            'Jul','Aug','Sep','Oct','Nov','Dec'
        };
        return (m >= 1 && m <= 12) ? months[m - 1] : String.valueOf(m);
    }
}
