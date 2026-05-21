/**
 * APIIntegrationService.cls
 * Handles external REST API callouts for threat intelligence:
 *  - VirusTotal API  (malware/IP reputation)
 *  - Splunk REST API (log fetching)
 *  - IBM QRadar API  (SIEM queries)
 */
public with sharing class APIIntegrationService {

    // Named Credential names (must match namedCredential metadata)
    private static final String VIRUSTOTAL_NC = 'callout:VirusTotal';
    private static final String SPLUNK_NC      = 'callout:Splunk';
    private static final String QRADAR_NC      = 'callout:IBMQRadar';

    // ─── VirusTotal ──────────────────────────────────────────────────────────

    /**
     * Checks an IP address against the VirusTotal API.
     * Returns a map with engine count, threat names, and verdict.
     */
    @AuraEnabled
    public static Map<String, Object> checkVirusTotal(String ipOrHash) {
        String endpoint = VIRUSTOTAL_NC + '/api/v3/ip_addresses/' + EncodingUtil.urlEncode(ipOrHash, 'UTF-8');

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');

        return executeCallout(req, 'VirusTotal');
    }

    /**
     * Submits a file hash for VirusTotal analysis.
     */
    @AuraEnabled
    public static Map<String, Object> submitHashToVirusTotal(String fileHash) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(VIRUSTOTAL_NC + '/api/v3/files/' + fileHash);
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');

        return executeCallout(req, 'VirusTotal-Hash');
    }

    // ─── Splunk ──────────────────────────────────────────────────────────────

    /**
     * Fetches recent security events from Splunk via REST API.
     */
    @AuraEnabled
    public static Map<String, Object> fetchSplunkLogs(String searchQuery, Integer maxResults) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(SPLUNK_NC + '/services/search/jobs/export');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        req.setHeader('Accept', 'application/json');

        String safeQuery = String.isNotBlank(searchQuery) ? searchQuery : 'search index=security | head 50';
        Integer maxCount = maxResults != null ? maxResults : 50;
        req.setBody('search=' + EncodingUtil.urlEncode(safeQuery, 'UTF-8')
            + '&count=' + maxCount + '&output_mode=json');

        return executeCallout(req, 'Splunk');
    }

    /**
     * Gets real-time security alerts from Splunk.
     */
    @AuraEnabled
    public static Map<String, Object> getSplunkAlerts() {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(SPLUNK_NC + '/services/alerts/fired_alerts?output_mode=json&count=20');
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');

        return executeCallout(req, 'Splunk-Alerts');
    }

    // ─── IBM QRadar ──────────────────────────────────────────────────────────

    /**
     * Queries IBM QRadar for offenses (detected threats).
     */
    @AuraEnabled
    public static Map<String, Object> queryQRadarOffenses(String filter) {
        String endpoint = QRADAR_NC + '/api/siem/offenses?filter='
            + EncodingUtil.urlEncode(
                String.isNotBlank(filter) ? filter : 'status=OPEN',
                'UTF-8'
              );

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');
        req.setHeader('Version', '14.0');

        return executeCallout(req, 'QRadar');
    }

    /**
     * Fetches log sources configured in QRadar.
     */
    @AuraEnabled
    public static Map<String, Object> queryQRadar(String endpoint) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(QRADAR_NC + (String.isNotBlank(endpoint) ? endpoint : '/api/config/log_sources/log_source_management/log_sources'));
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');
        req.setHeader('Version', '14.0');

        return executeCallout(req, 'QRadar-LogSources');
    }

    // ─── Utility ─────────────────────────────────────────────────────────────

    /**
     * Generic callout executor with error handling.
     */
    private static Map<String, Object> executeCallout(HttpRequest req, String source) {
        try {
            Http http = new Http();
            HttpResponse res = http.send(req);

            Map<String, Object> result = new Map<String, Object>{
                'source'     => source,
                'statusCode' => res.getStatusCode(),
                'status'     => res.getStatus()
            };

            if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
                result.put('success', true);
                if (String.isNotBlank(res.getBody())) {
                    result.put('data', JSON.deserializeUntyped(res.getBody()));
                }
            } else {
                result.put('success', false);
                result.put('error', 'HTTP ' + res.getStatusCode() + ': ' + res.getStatus());
                result.put('rawBody', res.getBody());
            }
            return result;
        } catch (System.CalloutException ce) {
            return new Map<String, Object>{
                'source'  => source,
                'success' => false,
                'error'   => 'Callout failed: ' + ce.getMessage()
            };
        } catch (Exception ex) {
            return new Map<String, Object>{
                'source'  => source,
                'success' => false,
                'error'   => 'Unexpected error: ' + ex.getMessage()
            };
        }
    }
}
