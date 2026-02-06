#!/usr/bin/env dirac
<!-- Example: Find and interact with UI elements using Accessibility API -->

<dirac>
  <output>Finding buttons in frontmost app...</output>
  
  <!-- Find all buttons and show summary -->
  <system>APP_PID=$(curl -s http://localhost:3030/api/frontmost-app | python3 -c 'import sys, json; print(json.load(sys.stdin)["app"]["pid"])'); echo "App PID: $APP_PID"; curl -s "http://localhost:3030/api/app/$APP_PID/elements/AXButton" | python3 -c "import sys, json; data = json.load(sys.stdin); print(f'Found {data[\"count\"]} buttons:'); [print(f'  - {elem.get(\"title\", \"(no title)\")} at ({elem[\"x\"]}, {elem[\"y\"]})') for elem in data['elements'][:10]]"</system>
  
  <output>

You can also find other UI elements:
- AXTextField: Text input fields
- AXStaticText: Labels and text
- AXMenuItem: Menu items
- AXWindow: Windows
- AXCheckBox: Checkboxes
- AXRadioButton: Radio buttons
</output>
</dirac>
