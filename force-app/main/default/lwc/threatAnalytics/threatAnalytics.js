// threatAnalytics.js
import { LightningElement, track, wire } from 'lwc';
import getIncidentsBySeverity from '@salesforce/apex/DashboardController.getIncidentsBySeverity';
import getIncidentsByType from '@salesforce/apex/DashboardController.getIncidentsByType';
import getMonthlyTrends from '@salesforce/apex/DashboardController.getMonthlyTrends';
import getAnalystPerformance from '@salesforce/apex/DashboardController.getAnalystPerformance';

const SEV_COLORS = { Low: '#66bb6a', Medium: '#ffa726', High: '#ef5350', Critical: '#b71c1c' };
const DOT_CLASSES = { Low: 'dot dot-low', Medium: 'dot dot-med', High: 'dot dot-high', Critical: 'dot dot-crit' };
const BAR_CLASSES = { Low: 'bar-fill bar-low', Medium: 'bar-fill bar-med', High: 'bar-fill bar-high', Critical: 'bar-fill bar-crit' };

export default class ThreatAnalytics extends LightningElement {

  @track selectedChart = 'severity';
  @track isLoading = true;
  @track error;

  @track _severityRaw = [];
  @track _typeRaw = [];
  @track _trendRaw = [];
  @track _analystRaw = [];

  @wire(getIncidentsBySeverity)
  wiredSeverity({ data, error }) {
    if (data) { this._severityRaw = data; this.isLoading = false; }
    else if (error) { this.error = error.body?.message; this.isLoading = false; }
  }

  @wire(getIncidentsByType)
  wiredType({ data, error }) {
    if (data) { this._typeRaw = data; }
    else if (error) { this.error = this.error || error.body?.message; }
  }

  @wire(getMonthlyTrends)
  wiredTrends({ data, error }) {
    if (data) { this._trendRaw = data; }
    else if (error) { this.error = this.error || error.body?.message; }
  }

  @wire(getAnalystPerformance)
  wiredAnalyst({ data, error }) {
    if (data) { this._analystRaw = data; }
    else if (error) { this.error = this.error || error.body?.message; }
  }

  get chartOptions() {
    return [
      { label: 'Severity Distribution', value: 'severity' },
      { label: 'Incident Types', value: 'type' },
      { label: 'Monthly Trends', value: 'trend' },
      { label: 'Analyst Performance', value: 'analyst' }
    ];
  }

  get showSeverityChart() { return this.selectedChart === 'severity'; }
  get showTypeChart() { return this.selectedChart === 'type'; }
  get showTrendChart() { return this.selectedChart === 'trend'; }
  get showAnalystChart() { return this.selectedChart === 'analyst'; }

  handleChartChange(e) { this.selectedChart = e.detail.value; }

  // ─── Computed chart data ─────────────────────────────────────────────────

  get severityData() {
    const total = this._severityRaw.reduce((s, i) => s + i.value, 0) || 1;
    return this._severityRaw.map(item => ({
      ...item,
      dotClass: DOT_CLASSES[item.label] || 'dot',
      barClass: BAR_CLASSES[item.label] || 'bar-fill',
      barStyle: `width:${Math.max(4, (item.value / total) * 100).toFixed(1)}%`
    }));
  }

  get typeData() {
    const max = Math.max(...this._typeRaw.map(i => i.value), 1);
    return this._typeRaw.map(item => ({
      ...item,
      barStyle: `width:${Math.max(4, (item.value / max) * 100).toFixed(1)}%`
    }));
  }

  get trendData() {
    const max = Math.max(...this._trendRaw.map(i => i.value), 1);
    return this._trendRaw.map(item => ({
      ...item,
      barStyle: `height:${Math.max(4, (item.value / max) * 100).toFixed(1)}%`
    }));
  }

  get analystData() { return this._analystRaw; }
}
