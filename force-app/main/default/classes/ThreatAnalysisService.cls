/**
 * ThreatAnalysisService.cls
 * AI-based threat severity prediction and categorization service.
 * Implements a rule-based scoring engine that simulates ML threat analysis.
 */
public with sharing class ThreatAnalysisService {

    // Threat type base scores (out of 100)
    private static final Map<String, Integer> THREAT_BASE_SCORES = new Map<String, Integer>{
        'Ransomware'      => 90,
        'Zero-Day Exploit'=> 95,
        'DDoS'            => 75,
        'Data Breach'     => 85,
        'Malware'         => 70,
        'Phishing'        => 60,
        'Insider Threat'  => 80,
        'Other'           => 50
    };

    // Severity multipliers
    private static final Map<String, Decimal> SEVERITY_MULTIPLIERS = new Map<String, Decimal>{
        'Critical' => 1.0,
        'High'     => 0.85,
        'Medium'   => 0.65,
        'Low'      => 0.40
    };

    // Known malicious IP ranges (simplified)
    private static final List<String> KNOWN_MALICIOUS_PREFIXES = new List<String>{
        '192.168.100.', '10.0.0.', '172.16.254.'
    };

    /**
     * Calculates a composite threat score (0–100) based on incident type,
     * severity, and source IP analysis.
     */
    @AuraEnabled
    public static Decimal calculateThreatScore(String incidentType, String severity, String sourceIp) {
        Decimal baseScore = THREAT_BASE_SCORES.containsKey(incidentType)
            ? THREAT_BASE_SCORES.get(incidentType)
            : 50;

        Decimal multiplier = SEVERITY_MULTIPLIERS.containsKey(severity)
            ? SEVERITY_MULTIPLIERS.get(severity)
            : 0.5;

        Decimal ipBonus = isMaliciousIp(sourceIp) ? 10 : 0;
        Decimal rawScore = (baseScore * multiplier) + ipBonus;

        // Clamp to 0–100
        return Math.min(100, Math.max(0, rawScore)).setScale(2);
    }

    /**
     * Predicts the recommended severity based on incident type and raw threat score.
     */
    @AuraEnabled
    public static String predictSeverity(String incidentType, String sourceIp) {
        Decimal score = calculateThreatScore(incidentType, 'High', sourceIp);

        if (score >= 85) return 'Critical';
        if (score >= 65) return 'High';
        if (score >= 40) return 'Medium';
        return 'Low';
    }

    /**
     * Categorizes a threat based on its type and score into a threat category label.
     */
    @AuraEnabled
    public static String categorizeThreat(String incidentType, Decimal threatScore) {
        if (threatScore >= 85) {
            return 'APT (Advanced Persistent Threat)';
        } else if (threatScore >= 65) {
            return 'Targeted Attack';
        } else if (threatScore >= 40) {
            return 'Opportunistic Attack';
        } else {
            return 'Low-Risk Anomaly';
        }
    }

    /**
     * Returns full analysis map for a given incident type + source IP.
     * Used by the LWC AI Predict button.
     */
    @AuraEnabled
    public static Map<String, Object> analyzeThreat(String incidentType, String sourceIp) {
        Decimal score     = calculateThreatScore(incidentType, 'High', sourceIp);
        String  severity  = predictSeverity(incidentType, sourceIp);
        String  category  = categorizeThreat(incidentType, score);
        String  recommendation = buildRecommendation(incidentType, severity);

        return new Map<String, Object>{
            'threatScore'    => score,
            'predictedSeverity' => severity,
            'category'       => category,
            'recommendation' => recommendation,
            'isMaliciousIp'  => isMaliciousIp(sourceIp)
        };
    }

    // ─── Private helpers ────────────────────────────────────────────────────

    private static Boolean isMaliciousIp(String ip) {
        if (String.isBlank(ip)) return false;
        for (String prefix : KNOWN_MALICIOUS_PREFIXES) {
            if (ip.startsWith(prefix)) return true;
        }
        return false;
    }

    private static String buildRecommendation(String incidentType, String severity) {
        String action = '';
        if (severity == 'Critical') {
            action = 'IMMEDIATE ACTION REQUIRED: Isolate affected systems, engage incident response team, escalate to CISO.';
        } else if (severity == 'High') {
            action = 'HIGH PRIORITY: Investigate source IP, apply patches, monitor network traffic closely.';
        } else if (severity == 'Medium') {
            action = 'MODERATE RISK: Review system logs, scan for indicators of compromise, update security rules.';
        } else {
            action = 'LOW RISK: Log and monitor. Review during next security review cycle.';
        }

        Map<String, String> typeActions = new Map<String, String>{
            'Ransomware'       => ' Backup all data immediately. Disconnect from network.',
            'Phishing'         => ' Notify affected users. Reset credentials.',
            'DDoS'             => ' Enable rate limiting. Contact upstream provider.',
            'Insider Threat'   => ' Revoke access immediately. Preserve audit logs.',
            'Data Breach'      => ' Identify exfiltrated data. Notify compliance team.',
            'Zero-Day Exploit' => ' Apply vendor patch or virtual patch. Enable IDS signatures.'
        };

        if (typeActions.containsKey(incidentType)) {
            action += typeActions.get(incidentType);
        }
        return action;
    }
}
