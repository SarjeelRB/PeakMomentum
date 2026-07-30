Created At: 2026-06-23T16:05:38Z
Completed At: 2026-06-23T16:05:38Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/app.html`
Total Lines: 844
Total Bytes: 39529
Showing lines 800 to 844
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
800: 
801:     <!-- Footer — all 3 buttons always visible -->
802:     <div id="tp-footer">
803:       <button class="tp-foot-btn" id="tp-kb-toggle" onclick="TP.keyboard()" style="font-size:18px;padding:8px 12px;" title="Switch input mode">⌨</button>
804:       <div id="tp-spacer"></div>
805:       <button class="tp-foot-btn" onclick="TP.clear()">Clear</button>
806:       <button class="tp-foot-btn" onclick="TP.cancel()">Cancel</button>
807:       <button id="tp-set-btn" onclick="TP.confirm()">Set</button>
808:     </div>
809:   </div>
810: </div>
811: 
812: <!-- ===== PAGE LOADER — fetches pages/*.html into screen divs ===== -->
813: <script>
814: (function() {
815:   var pages = [
816:     'habits', 'performance', 'focus', 'coach',
817:     'journal', 'breathing', 'add', 'achievements',
818:     'settings', 'tracking'
819:   ];
820: 
821:   var promises = pages.map(function(name) {
822:     return fetch('pages/' + name + '.html')
823:       .then(function(r) { return r.text(); })
824:       .then(function(html) {
825:         var el = document.getElementById('s-' + name);
826:         if (el) el.innerHTML = html;
827:       })
828:       .catch(function(e) {
829:         console.warn('Could not load page: ' + name, e);
830:       });
831:   });
832: 
833:   Promise.all(promises).then(function() {
834:     // All pages loaded — now bootstrap the app
835:     var s = document.createElement('script');
836:     s.src = 'js/app.js';
837:     document.body.appendChild(s);
838:   });
839: })();
840: </script>
841: 
842: </body>
843: </html>
844: 
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
