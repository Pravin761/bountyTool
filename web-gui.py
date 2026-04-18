#!/usr/bin/env python3
"""
Bug Bounty Recon - Web GUI
Real-time dashboard for bug bounty scanning
"""

from flask import Flask, render_template, request, jsonify, send_from_directory
from flask_socketio import SocketIO, emit
import subprocess
import threading
import os
import json
import time
from datetime import datetime

app = Flask(__name__)
app.config['SECRET_KEY'] = 'bugbounty_secret_key_2024'
socketio = SocketIO(app, cors_allowed_origins="*")

# Global variables
active_scans = {}
scan_results = {}

class ScanMonitor:
    def __init__(self, domain, scan_id):
        self.domain = domain
        self.scan_id = scan_id
        self.process = None
        self.output_dir = None
        
    def run_scan(self):
        """Background mein scan chalao"""
        try:
            # Create output directory
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            self.output_dir = f"recon_{self.domain}_{timestamp}"
            
            # Start scan process
            cmd = f"./bug-bounty-recon.sh {self.domain}"
            self.process = subprocess.Popen(
                cmd,
                shell=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                universal_newlines=True,
                bufsize=1
            )
            
            # Monitor output
            for line in self.process.stdout:
                self.parse_output(line)
                
        except Exception as e:
            self.send_update('error', str(e))
    
    def parse_output(self, line):
        """Output parse karo aur GUI ko update karo"""
        line = line.strip()
        
        # Progress updates
        if '[✓]' in line or '[+]' in line:
            self.send_update('progress', line)
        elif '[⚡]' in line:
            self.send_update('status', line)
        elif 'found:' in line.lower() or 'discovered:' in line.lower():
            self.send_update('finding', line)
        elif 'CRITICAL' in line or 'HIGH' in line:
            self.send_update('alert', line)
        
        # Check for result files
        self.check_results()
    
    def send_update(self, update_type, message):
        """SocketIO se GUI ko update bhejo"""
        socketio.emit('scan_update', {
            'scan_id': self.scan_id,
            'type': update_type,
            'message': message,
            'timestamp': datetime.now().strftime("%H:%M:%S")
        })
    
    def check_results(self):
        """Result files check karo"""
        if not self.output_dir or not os.path.exists(self.output_dir):
            return
        
        results = {
            'subdomains': self.count_lines(f"{self.output_dir}/subs.txt"),
            'alive_hosts': self.count_lines(f"{self.output_dir}/alive.txt"),
            'urls': self.count_lines(f"{self.output_dir}/urls.txt"),
            'high_confidence': self.count_lines(f"{self.output_dir}/high_confidence_findings.txt"),
            'xss': self.count_lines(f"{self.output_dir}/xss_confirmed.txt"),
            'sqli': self.count_lines(f"{self.output_dir}/sqli_high_confidence.txt"),
            'ssrf': self.count_lines(f"{self.output_dir}/ssrf_oob_confirmed.txt"),
        }
        
        scan_results[self.scan_id] = results
        
        socketio.emit('results_update', {
            'scan_id': self.scan_id,
            'results': results
        })
    
    def count_lines(self, filepath):
        """File mein lines count karo"""
        try:
            with open(filepath, 'r') as f:
                return len(f.readlines())
        except:
            return 0

@app.route('/')
def index():
    """Main dashboard page"""
    return render_template('index.html')

@app.route('/start_scan', methods=['POST'])
def start_scan():
    """Naya scan start karo"""
    data = request.json
    domain = data.get('domain', '').strip()
    
    if not domain:
        return jsonify({'error': 'Domain required'}), 400
    
    # Generate scan ID
    scan_id = f"scan_{int(time.time())}"
    
    # Create monitor
    monitor = ScanMonitor(domain, scan_id)
    active_scans[scan_id] = monitor
    
    # Start scan in background thread
    thread = threading.Thread(target=monitor.run_scan)
    thread.daemon = True
    thread.start()
    
    return jsonify({
        'success': True,
        'scan_id': scan_id,
        'domain': domain
    })

@app.route('/get_results/<scan_id>')
def get_results(scan_id):
    """Scan results return karo"""
    if scan_id in scan_results:
        return jsonify(scan_results[scan_id])
    return jsonify({'error': 'Scan not found'}), 404

@app.route('/download/<scan_id>/<filename>')
def download_file(scan_id, filename):
    """Result files download karo"""
    if scan_id in active_scans:
        output_dir = active_scans[scan_id].output_dir
        if output_dir and os.path.exists(output_dir):
            return send_from_directory(output_dir, filename)
    return "File not found", 404

if __name__ == '__main__':
    print("🚀 Bug Bounty Recon GUI Starting...")
    print("📡 Open browser: http://localhost:5000")
    socketio.run(app, host='0.0.0.0', port=5000, debug=True)
