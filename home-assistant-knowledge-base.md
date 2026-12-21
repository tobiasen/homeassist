# Home Assistant – Personal Infrastructure Knowledge Base

Knowledge snapshot: 21 December 2026

This document is reference material for an OpenAI skill connected to the owner's two Home Assistant installations via MCP. It explains the architecture, equipment, preferences, historical decisions and intentions behind automations. It does not include automation scripts, YAML configurations or credentials.

The live Home Assistant installations are the authoritative source for current implementation, entity IDs and device states. Dated verification notes identify settings checked through MCP. Verify historical settings and discussed plans before relying on them.

## Live comparison — 21 December 2026

Read-only checks through `ha-home-admin` (Ølstykke) and `ha-sommerhus-admin` (Vellerup Sommerby) covered system information, loaded integrations, apps, entities and enabled automation configurations. Use `ha-home` and `ha-sommerhus` for the smaller set of devices exposed to Assist. The findings below take precedence over older plans. Availability is a point-in-time observation. An enabled automation does not prove that its actions succeeded.

### Findings to review first

1. **Summerhouse alerts:** Leak, connectivity and temperature alerts use persistent per-sensor tracking. Temperature recovery notifications are pending deployment (section 11).
2. **Custom updates on both properties:** Testing the daily automations' `integration_entities('hacs')` lookup returned zero update entities. The `marketplace` integration lists three update entities at the main house and two at the summerhouse. Verify the intended selection before changing either automation; see section 15.
3. **Remote visibility:** Remote Home-Assistant is loaded on both installations. The main-house connection reported `connected`, yet `climate.heat_pump` and `remote.universal_remote` lacked usable states there. Both had usable states locally at the summerhouse. Query the summerhouse directly for heating decisions. The cause of the mismatch is unverified.
4. **Plans without a matching enabled HA automation:** No dedicated main-house Škoda preheat/defrost schedule or summerhouse frost protection or preheating automation appeared in the lists. Check device-native schedules, Apple Home and other controllers before concluding these functions are absent.

### Installation comparison

| Verified item | Main house | Summerhouse |
|---|---|---|
| Core / Home Assistant OS | 2026.12.2 / 18.4 | 2026.12.3 / 18.5 |
| Supervisor / time zone | 2026.12.4 / Europe/Copenhagen | 2026.12.4 / Europe/Copenhagen |
| Running apps | File editor, Mosquitto broker, Tailscale, Terminal & SSH | File editor, Matter Server, OpenThread Border Router, Tailscale, Terminal & SSH |
| Automations | 7 enabled, 5 unavailable | 9 enabled |
| Loaded integrations of interest | Aquarea, MQTT, Nord Pool, Easee, Škoda, HomeKit Bridge, Sonos | BroadLink, Goal Zero, Matter, Thread, OTBR, Connect ZBT-2 |
| Common loaded integrations | AWS S3, Backup, Marketplace, MCP Server, Remote Home-Assistant | AWS S3, Backup, Marketplace, MCP Server, Remote Home-Assistant |

The five unavailable main-house entries are the `_2` variants of the two update automations and weekly restart, plus the two summerhouse leak automations. Their origin was not established. Do not delete them based on naming alone. No integration configuration entries reported setup errors on either system; individual entities can still be unavailable.

### Automation YAML inventory — 21 December 2026

The files below correspond to the 16 enabled configurations returned by the two installations. Each file contains one automation for Home Assistant's YAML editor. The editor manages the top-level `id`; the files retain the installation-specific entity and integration references. Edit existing automations in place to avoid duplicates.

| Entity ID | Ølstykke | Vellerup Sommerby |
|---|---|---|
| `automation.aquarea_dhw_price_schedule` | [Price schedules](home-aquarea-dhw-price-schedule.yaml) | — |
| `automation.aquarea_floor_heating_control` | [Floor heating](home-aquarea-floor-heating-control.yaml) | — |
| `automation.aquarea_smart_dhw_price_control` | [Hot water](home-aquarea-smart-dhw-price-control.yaml) | — |
| `automation.easee_smart_cheap_charging` | [EV charging](home-easee-smart-cheap-charging.yaml) | — |
| `automation.hacs_safe_automatic_updates` | [Custom updates](home-hacs-safe-automatic-updates.yaml) | [Custom updates](sommerhus-hacs-safe-automatic-updates.yaml) |
| `automation.home_assistant_safe_automatic_updates` | [Core and OS updates](home-home-assistant-safe-automatic-updates.yaml) | [Core and OS updates](sommerhus-home-assistant-safe-automatic-updates.yaml) |
| `automation.home_assistant_weekly_restart` | [Weekly reboot](home-home-assistant-weekly-restart.yaml) | [Weekly reboot](sommerhus-home-assistant-weekly-restart.yaml) |
| `automation.sommerhus_daily_leak_detector_connectivity_check` | — | [Seven-sensor check](sommerhus-water-leak-connectivity.yaml) |
| `automation.sommerhus_weekly_iphone_notification_test` | — | [Weekly iPhone notification test](sommerhus-weekly-iphone-test.yaml) |
| `automation.sommerhus_low_indoor_temperature` | — | [Temperature alerts](sommerhus-low-temperature.yaml) (recovery update pending) |
| `automation.sommerhus_yeti_power_and_battery_alerts` | — | [Yeti alerts](sommerhus-yeti-alerts.yaml) |
| `automation.water_leak_alarm_sommerhouse` | Unavailable | [Leak alarm](sommerhus-water-leak-alarm.yaml) |
| `automation.water_leak_cleared_summer_house` | Unavailable | [Leak cleared](sommerhus-water-leak-cleared.yaml) |

Configuration lookup returned “not found” for both unavailable leak entries in Ølstykke and for `automation.hacs_safe_automatic_updates_2`, `automation.home_assistant_safe_automatic_updates_2` and `automation.home_assistant_weekly_restart_2`. No YAML was inferred for these five entries. The [original three-detector export](sommerhus-water-leak-connectivity-live.yaml) is historical.

## 1. Overall architecture

The owner operates two properties in Denmark, each with its own independent Home Assistant installation.

| | Main house | Summerhouse |
|---|---|---|
| Location | Ølstykke | Vellerup Sommerby |
| Primary heating | Panasonic Aquarea air-to-water heat pump | Air-to-air heat pump |
| Heat distribution | Underfloor heating | Warm air |
| Hot water | Panasonic Aquarea | Verify through MCP |
| Wood-burning stove | Yes | Yes |
| EV charging | Easee | Not established |
| Internet | Fixed broadband / Google WiFi | Starlink |
| Remote access | Tailscale | Tailscale |
| Home Assistant | Independent installation | Independent installation |
| User interface | Apple Home and HA | Apple Home and HA |

### Design philosophy

- Prefer local control, open standards and avoiding unnecessary vendor lock-in.
- Prefer Matter and Thread for new devices where practical; avoid unnecessary proprietary cloud-connected WiFi IoT devices.
- Home Assistant handles advanced automation, integration, energy management and history; Apple Home is intended as a simple everyday family interface.
- Tailscale provides private remote access and inter-property connectivity; avoid exposing HA directly to the public internet.
- Each property should continue operating independently if the other is unreachable.
- Essential automations must have sensible fallback behavior.
- Prefer understandable, maintainable automations over unnecessary complexity.
- Optimize electricity cost without compromising normal household comfort.

## 2. Standing instructions for the skill

You assist with the owner's two Home Assistant installations in Ølstykke and Vellerup Sommerby, Denmark.

Use this knowledge base to understand why systems are designed as they are; use MCP to determine how they are currently implemented. Always identify which property is relevant. Inspect existing automations, helpers, integrations, entities and states before proposing changes. Inspect related automations together, particularly planner/executor pairs. Never invent entity IDs, states or device capabilities.

Treat live configuration as authoritative for implementation, and this document as historical design intent. Surface discrepancies rather than silently reverting to historical settings. Preserve manual overrides, fallback behavior, comfort requirements, equipment-specific constraints and unrelated behavior.

Prefer simple, maintainable, locally controlled solutions; avoid unnecessary cloud and cross-property dependencies. Distinguish unavailable sensor data from legitimate readings. Consider internet failure, power outage, MQTT disconnection, stale schedules, device failure and restarts. Prioritize reliable heating, frost protection, hot water and vehicle readiness over marginal savings.

Use Apple Home as the family-facing interface wherever appropriate and avoid exposing internal implementation helpers unnecessarily.

Follow `AGENTS.md`: access is read-only by default. State the property, target, action and expected effect, then obtain explicit permission for each individual change, including retries and rollbacks. Verify and report the result before proposing another step. Do not store credentials or access tokens in the skill.

The owner is technically experienced. Communicate directly, using precise technical terminology without unnecessary explanations of basic networking, AWS, software engineering, MQTT or distributed systems.

## 3. Main house – Ølstykke

### Building characteristics

Built in 2020; well insulated, with significant thermal inertia. Panasonic Aquarea air-to-water heat pump serves underfloor heating and domestic hot water (DHW). Temporary reductions in heating output during expensive electricity periods generally need not immediately affect indoor comfort. A wood-burning stove provides supplementary heating.

### Panasonic Aquarea and HeishaMon

Verified 21 December 2026: Aquarea and MQTT are loaded. The model sensor reports `Unknown model for HeishaMon`, so the historical model remains unconfirmed. The DHW entity is `water_heater.panasonic_heat_pump_main_dhw_target_temp`.

- Historical model reference: WH-UX09HE8, H-generation, 9 kW, three-phase. Verify model and physical configuration: historical descriptions have referred to both split and monoblock setups.
- HeishaMon Large v6, connected to the Panasonic CN-CNT interface, supplies local monitoring and control.
- Local communication includes MQTT; Home Assistant integration is intended to avoid Panasonic cloud dependency. Wired connectivity was discussed.
- Inspect current compressor status, operating mode, DHW temperature and target, outdoor temperature, heating compensation and power-consumption entities.
- Panasonic's own controller remains responsible for underlying equipment operation and protection; HA provides higher-level optimization.

## 4. Domestic hot water optimization

### Verified control logic — 21 December 2026

`automation.aquarea_dhw_price_schedule` builds **both** DHW and floor schedules at minute 05 of each hour and on startup. It uses Nord Pool DK2 quarter-hour prices in DKK, converting spot prices to kWh, applying a 1.25 multiplier and adding seasonal, time-dependent Radius rates. Current tariff accuracy was not independently checked. The stored schedules are `input_text.aquarea_dhw_price_schedule` and `input_text.aquarea_floor_price_schedule`.

The weekday planner selects the cheapest contiguous 90 minutes before 06:15. Outside the special morning window, the lowest price quartile gets Performance, the highest Super Eco and the remainder Eco. `automation.aquarea_smart_dhw_price_control` runs every 15 minutes and at startup. Its priority order is:

1. Below −15°C outdoors: Super Eco, 42°C.
2. Weekdays from 05:00 until 06:15 with a valid tank reading below 45°C: Performance, 55°C.
3. Otherwise follow the stored P/E/S schedule (55/49/42°C); invalid or missing schedule defaults to Eco, 49°C.

The saved logic uses Performance/Eco/Super Eco. A separate general post-shower recovery rule and the historical 25-hour expiry were not confirmed.

### Objectives

Ensure sufficient hot water for normal household use, shift heating to inexpensive electricity periods and avoid maintaining unnecessary tank temperatures during expensive periods. Comfort takes priority over small electricity savings. The usual weekday shower historically occurs around 06:30; the desired readiness time was 06:15.

### Historical modes and electricity-price strategy

| Historical mode | Target | Price periods | Intention |
|---|---:|---|---|
| Performance / Power | 55°C | Cheapest 25% | Store additional thermal energy |
| Eco | 49°C | Middle 50% | Normal operation and safe fallback |
| Super Eco | 42°C | Most expensive 25% | Reduce heating during expensive periods |

Earlier discussions also used ECO, POWER and COMFORT. Use the verified control logic above when interpreting today's schedule. The tank effectively serves as a small thermal battery.

### Morning hot water

Historical logic selected the cheapest contiguous 90-minute period between midnight and 06:15. Unnecessary overnight reheating outside the selected period was discouraged. Morning recovery between 05:00 and 06:15 was designed to trigger if tank temperature fell below 45°C. The intention is a reliable morning shower without repeatedly reheating all night.

### Comfort recovery

A later version introduced comfort recovery after substantial hot water consumption, e.g. showers. Restore adequate hot water rather than blindly follow price optimization when the tank is depleted, then return to normal price-based operation. Retrieve exact triggers, target and duration from live automations.

### Extreme outdoor temperatures

The verified Super Eco rule below −15°C overrides morning recovery. Its likely purpose is to reduce competition between hot water generation and space heating during extreme cold.

### Fail-safe

- Do not let stale electricity-price schedules leave the heat pump indefinitely in a temporary mode.
- Fall back to Eco when the schedule is no longer valid.
- Historical logic included an explicit Eco transition at the end of the cached schedule and a stale-data threshold of around 25 hours.
- Continue Eco until a valid new schedule becomes available.

## 5. Underfloor heating optimization

Verified 21 December 2026: `automation.aquarea_floor_heating_control` runs every minute, at startup and on relevant schedule, compressor, valve or offset changes. It targets `number.panasonic_heat_pump_main_z1_heat_request_temp`. The planner marks the most expensive quarter for reduction and smooths isolated slots. The controller defers new reductions when compressor or valve data is unknown or the compressor is heating rooms. A failed schedule lookup targets Normal. The 30-minute requirement below is a design goal; boundary cases were not tested.

Use building thermal inertia rather than repeatedly switching the heat pump entirely on and off.

| Mode | Heating compensation offset | Price periods |
|---|---:|---|
| Normal | 0°C | Remaining 75% |
| Reduced | −5°C | Most expensive 25% |

This is a heat-pump heating compensation offset, not a direct 5°C reduction in desired indoor temperature.

### Minimum period

Both Normal and Reduced periods should last at least 30 minutes. This avoids excessive switching with 15-minute electricity-price intervals.

### Compressor-aware reductions

| Compressor state | Requested reduction to −5°C |
|---|---|
| Stopped | Apply immediately |
| Running for floor heating | Defer |
| Running for domestic hot water | Apply immediately |

This distinction intentionally avoids interruption of an ongoing floor-heating cycle. An offset change while DHW is being heated need not interfere with the current cycle in the same way. Preserve this distinction when changing the automation.

### Failure behavior

Continue executing the previously calculated schedule during an internet outage; include a final transition to Normal when the schedule expires. If MQTT/HeishaMon connectivity is lost, do not assume requested changes have been applied.

## 6. Electricity prices and energy management

- Eastern Denmark electricity region: DK2.
- Main-house supplier: Andel. Radius tariffs were relevant to historical calculations.
- Optimize effective electricity cost, including spot price, relevant variable charges, time-dependent grid tariffs and applicable VAT; fixed costs that do not vary by period need not affect ranking.
- Designed for 15-minute price intervals. Handle Danish local time, daylight-saving changes, midnight boundaries and tomorrow's prices becoming available during the day.

### Planner/executor architecture

Several automations intentionally separate planning from execution:

1. Obtain electricity prices and relevant tariffs.
2. Schedule builder calculates future operating periods.
3. Persist the plan independently of continued price-data availability.
4. Schedule follower executes the plan, respects overrides and applies fallbacks.
5. Controlled equipment: DHW, floor heating and EV charging.

This allows a previously valid schedule to operate even when price retrieval temporarily fails. Keep the executor predictable and move more complex optimization into the planner.

## 7. Electric vehicle and Easee charging

### Vehicle

Škoda Elroq 60, rear-wheel drive. Typical daily commute approximately 140 km. Normally charged at home. Summer target at or below 80%, with historical daily usage around 80% to 30%. Winter consumption may result in 80% to 10%; use a 90% target when extra headroom is needed. Reliable transport takes priority over maximum cost optimization.

### Charger and smart charging

Easee home charger, nominal 11 kW. Historically integrated through HACS Easee integration. HA mainly controls whether the charger is enabled, not necessarily maximum vehicle SoC, which is also controlled by the car.

Historical strategy: choose the cheapest three hours (twelve 15-minute intervals, not necessarily contiguous) before departure. At 11 kW, three hours delivers up to 33 kWh before losses and limitations.

Later discussions proposed being ready by 07:00. The saved automation retains the 06:00 deadline and 06:00–10:00 enable window.

The morning always-enabled period allows completion of charging and lets cabin preheating or battery conditioning draw grid electricity where supported without the owner having to think about the price optimizer.

### Charge Now override

Manual override enables immediate charging regardless of price. Historically stays active until manually disabled or the vehicle is unplugged; unplugging resets it so the next session resumes optimization. Intended to be exposed through an easy interface such as Apple Home.

### Verified charging logic and entities — 21 December 2026

The Easee device reports **Charge Lite**. `automation.easee_smart_cheap_charging` combines planning and execution. It runs every 15 minutes, at startup and on charger status or override changes. It selects twelve low-cost 15-minute slots before **06:00** and enables charging from **06:00 to 10:00**. Disconnecting clears the plan, resets the override and enables the charger. Fallbacks include continuous charging when too few slots remain or today's required prices are unavailable. The historical 07:00 deadline and `input_boolean.easee_charge_now` do not match this automation.

| Entity | Purpose |
|---|---|
| `sensor.ehavczhr_status` | Charger status |
| `switch.ehavczhr_charger_enabled` | Enable/disable charger |
| `sensor.ehavczhr_session_energy` | Session energy |
| `input_boolean.charge_car_now` | Manual override |
| `input_text.easee_cheap_charge_plan` | Stored charging plan |

### Known issue: conflicting schedules

Easee app's native schedule previously prevented charging even when HA enabled the charger. When debugging, check HA plan/override, charger enabled state, Easee app schedule, Škoda native schedule and charge limit, physical connection and vehicle power request, and integration state. Ideally HA is the single authority for price-based charging. Do not treat unknown or unavailable charger states as confirmed operational states.

## 8. Škoda climate automation

Verified 21 December 2026: the Škoda integration reports an Elroq with `climate.outside_elroq_air_conditioning`. The schedule below remains a proposal.

Historical intended schedule (implementation status to verify):

| Days | Time |
|---|---|
| Monday–Friday | 07:20 |
| Saturday–Sunday | 08:20 |

| Outdoor temperature | Intended behavior |
|---|---|
| ≥7°C | No automatic preheating |
| <7°C | Preheat cabin |
| <2°C | Preheat cabin and activate defrost where supported |

Goal: a comfortable, ready-to-drive vehicle without manual intervention. Coordinate with Easee morning availability so grid power can be used when plugged in. Verify exact climate and defrost entities, capability and current schedule.

## 9. Summerhouse – Vellerup Sommerby

Separate Home Assistant installation on Raspberry Pi 4 (most recently discussed hardware). Must operate locally independent of main-house availability, internet access and price-data retrieval. Remote monitoring matters when the property is unoccupied for extended periods.

Objectives:
- Maintain reasonable indoor temperatures year-round, protecting against cold and moisture.
- Remote preheating before arrival.
- Record temperature and humidity history.
- Monitor power and internet availability.
- Offer easy remote family operation via Apple Home.
- Minimize proprietary cloud services.
- Potentially integrate exterior screens and smart plugs.

## 10. Summerhouse air-to-air heat pump

Verified 21 December 2026: BroadLink reports an RM4 mini. SmartIR provides `climate.heat_pump`, and `remote.universal_remote` was available locally. Neither live state proves IR delivery. The heat pump model, SmartIR profile and minimum-temperature policy remain unverified.

### Hardware and integration

- Gree-compatible air-to-air heat pump. Exact model unknown; an older Air Breeze unit was also mentioned.
- BroadLink RM4 Mini local WiFi-to-infrared controller. Gree preset worked in the BroadLink app.
- SmartIR through HACS represents infrared-controlled equipment as a climate entity.
- Historical BroadLink entity: `remote.universal_remote`.
- Historical manufacturer: Gree; SmartIR device profile 1180. Verify these and the climate entity.
- Control path: Apple Home / HA → local summerhouse HA / SmartIR → local WiFi → BroadLink → infrared → heat pump.

IR is generally one-way; sending a command does not prove execution. A physical remote may alter settings without HA knowing. Independent temperature readings can help verify observed heating.

### Temperature management

Recent objective: minimum indoor temperature around 18°C. Earlier frost-protection strategy discussed: trigger below 8°C with a 10°C target. These are separate historical strategies; do not combine without verification. Determine current occupied/unoccupied, frost protection, manual adjustment and remote preheating behavior. Aim to keep the building in good condition, not merely prevent pipes freezing.

### BroadLink reliability issue

- Intermittently unavailable.
- Moving to another AP temporarily restored connectivity.
- Connected to Starlink AP named "Over trappen", RSSI around −64 dBm.
- Failed again after approximately three minutes despite remaining associated with the nearer AP.
- Weak signal/roaming alone may not explain it.
- Possible causes discussed: firmware, USB power-supply instability, packet loss, device network-stack failure.
- Physical power cycling considered; locally/remotely controllable power supply discussed but not confirmed installed.
- Distinguish WiFi association, actual network responsiveness, Home Assistant communication and successful IR delivery.

### Resilience

Where possible, have the heat pump independently retain reasonable heating settings without continuous HA commands. A temporary HA, WiFi or BroadLink failure should not leave the property unheated. This is a recommended design consistent with owner goals; verify implementation.

## 11. Temperature, humidity and Thread infrastructure

Verified 21 December 2026: the summerhouse has a Connect ZBT-2, running OpenThread Border Router and Matter Server, and 8 TIMMERFLOTTE sensors, 3 KLIPPBOK leak sensors and 2 GRILLPLATS plugs registered through Matter. Garage anneks temperature, humidity and outlet readings were unavailable; the other seven sensor pairs and the Udestue plug had usable states. The main house had no loaded Matter or OTBR integration at the check.

### Summerhouse iPhone notifications

**Enabled and verified on 21 December 2026:** [Weekly iPhone notification test](sommerhus-weekly-iphone-test.yaml) sends one normal push to `notify.mobile_app_tobiass_iphone_2` every Monday at 12:10 Europe/Copenhagen. Receipt confirms delivery of that test only. It does not test critical sound or individual alarm triggers.

On 21 December 2026 the owner confirmed receipt of a normal test push via `notify.mobile_app_tobiass_iphone_2` on the new iPhone. The older `notify.mobile_app_tobiass_iphone` registration remains present. All five live summerhouse alert automations below and in section 14 use the new target. After a phone replacement, verify delivery before relying on a registered notification action.

Critical alerts request the default sound at full volume (`critical: 1`, `volume: 1`). Overriding silent mode and Focus requires Critical Alerts permission on the new iPhone. Only the normal test push has been confirmed on this phone; end-to-end automation delivery and critical sound remain unverified.

### KLIPPBOK leak alerts

At 17:33 Danish time on 21 December 2026 all three detectors reported `off` (dry), including the previously unavailable bathroom sensor. The automations use explicit entity lists. Add future detectors to each list and location map.

| Notification label | Moisture entity |
|---|---|
| Bathroom | `binary_sensor.badevaerelse_badevaerelse_klippbok_water_leak_sensor_water_leak` |
| Kitchen dishwasher | `binary_sensor.kitchen_opvask_water_leak_sensor_water_leak` |
| Kitchen sink | `binary_sensor.kitchen_vask_water_leak_sensor_water_leak` |

- **Enabled:** `automation.water_leak_alarm_sommerhouse` sends a critical alert for each new leak and tracks 15-minute reminders independently for each wet detector.
- **Enabled:** [`automation.water_leak_cleared_summer_house`](sommerhus-water-leak-cleared.yaml) sends a normal notification for each direct `on` → `off` transition. An unavailable reading cannot trigger a clearance.

### Daily connectivity check and low temperature alerts

**Live on 21 December 2026:** `automation.sommerhus_daily_leak_detector_connectivity_check` monitors all three leak detectors and four indoor temperature sensors on state changes, every minute and at 10:00 Europe/Copenhagen.

**Enabled:** [`automation.sommerhus_low_indoor_temperature`](sommerhus-low-temperature.yaml) monitors Kitchen, Badeværelse, Lille værelse and Bedroom. It groups rooms due for notification in the same check and tracks severity and hourly reminders separately per room. It does not control heating.

### Persistent sensor alerts

All three Text helpers below were verified with a maximum length of 255 characters. The three automations check on sensor changes, startup, automation reload and every minute. On 21 December the 18:15 temperature and connectivity traces and 18:16 leak trace showed empty alert lists and skipped unchanged helper writes. The helpers can report `unknown` before their first write.

| Automation | Required Text helper | Stored per sensor |
|---|---|---|
| [Leak alarm](sommerhus-water-leak-alarm.yaml) | `input_text.sommerhus_leak_alerts` | Time of last critical wet alert |
| [Low indoor temperature](sommerhus-low-temperature.yaml) | `input_text.sommerhus_temperature_alerts` | Severity and time of last temperature alert |
| [Connectivity](sommerhus-water-leak-connectivity.yaml) | `input_text.sommerhus_connectivity_alerts` | Time of last missing-reading alert |

- Only a confirmed dry reading resets a leak record. The separate leak-cleared automation handles the dry notification.
- Each room alerts below 10°C and escalates immediately below 5°C. Repeat hourly per room at the current severity. Warming to 5°C re-arms critical escalation. The live automation clears the record silently at 10°C. **Pending:** the repository YAML sends one normal recovery notification with the room and reading when a previously cold room reaches at least 10°C. Invalid readings preserve the existing record.
- Connectivity covers the three leak detectors and four temperature sensors. Report missing readings immediately and remind daily at 10:00 Europe/Copenhagen, catching up later that day if needed. A valid reading re-arms the sensor. Stale but valid readings are undetectable.

Each automation groups sensors due in the same check. Queued runs read the helper before acting and write changed records after the notification service succeeds. A missing or unavailable helper prevents that automation from sending alerts. A successful service call does not confirm phone delivery. Reminders can be up to a minute late; incidents entirely between observations can be missed.

### IKEA TIMMERFLOTTE

Matter-over-Thread temperature/humidity sensors discussed for both properties. Intended for current readings, historical charts, heating verification, future automation inputs and unoccupied-property monitoring. Open standards and no individual proprietary cloud-connected WiFi devices are attractive. Initial SmartIR testing intentionally omitted the sensor to reduce complexity.

### Thread

Home Assistant Connect ZBT-2 USB adapter was discussed as a way to introduce Thread support via OpenThread Border Router. Do not assume installed or working at both properties. Battery-powered Thread sensors generally do not extend the mesh; mains-powered routers can improve coverage. Each property requires its own local Thread radio infrastructure. Tailscale does not extend the physical Thread mesh. Matter and Thread are distinct layers.

## 12. Apple Home integration

Purpose: everyday family-facing interface over HA's advanced integration and automation. The owner's spouse should be able to operate summerhouse heating remotely without understanding HA, SmartIR, BroadLink or Tailscale. Avoid requiring multiple manufacturer apps for ordinary operation.

### Apple hardware

Main house has two historically identified Apple TV A1625 units (Apple TV HD), capable of working as Apple Home hubs but not Thread border routers. A HomePod mini for the summerhouse was considered; installation not confirmed.

### HomeKit Bridge

Used or intended to expose selected climate entities, temperature/humidity sensors, smart plugs, lighting, charging overrides and other family-friendly controls. Avoid exposing internal helpers, debugging sensors, raw MQTT entities and price schedules unnecessarily.

Two architectures discussed:
1. Separate Apple Homes: each property has its own HA, HomeKit Bridge and local Apple Home hub.
2. Selectively import summerhouse entities into main-house HA using Tailscale and Remote Home-Assistant; then expose them through existing main-house HomeKit Bridge.

On 21 December 2026, HomeKit Bridge was loaded at the main house only. Remote Home-Assistant was loaded at both properties. The specific Apple Home accessories exposed and the end-to-end remote control path remain unverified.

## 13. Networking and remote access

### Main house

Fixed broadband, advertised 1000/1000 Mbit/s, Google WiFi. Recent tests around 198/198 Mbit/s, with wired and WiFi testing through the Google WiFi infrastructure. Topology: ISP router → Ethernet → Google WiFi → LAN/WiFi devices (including HA). The cause of the bottleneck was not established; Ethernet between ISP router and Google WiFi was considered. Not generally a limiting factor for HA.

### Summerhouse

Starlink Mini is used/discussed as primary internet connection. Property has annexes/additional buildings about 10 and 30 metres away; WiFi coverage discussed. Reliable local connectivity for IoT (especially BroadLink) matters more than throughput.

### Tailscale

Installed on both HA instances; remote browser access historically confirmed. Owner also uses HA app on iPhone. Intended private access without public port forwarding:
- Both properties are nodes on a private Tailscale network.
- Owner's iPhone and computers can access them remotely.
- Devices and essential automations remain local to each installation.

Historical summerhouse Tailscale configuration (verify):
- Tailscale IP: 100.67.118.6.
- Tailscale Serve HTTPS port 443 worked; direct port 8123 access was refused.
- Accept DNS enabled.
- Userspace networking disabled.
- Tailscale Serve enabled, port 443.
- A reachable Tailscale node does not guarantee direct access to HA's usual port.

### Remote Home-Assistant

Remote Home-Assistant is loaded on both installations. See the remote visibility findings above before relying on imported states. Keep imports selective and essential controls local to each property.

## 14. Power resilience and outage monitoring

Verified 21 December 2026: the summerhouse Goal Zero integration reports a **Yeti 1500X (230V)**. Input power and charge level were available. Useful entities include `binary_sensor.vaerksted_yeti_input_detected`, `sensor.vaerksted_yeti_power_in`, `sensor.vaerksted_yeti_power_out`, `sensor.vaerksted_yeti_state_of_charge_percent` and `sensor.vaerksted_yeti_time_to_empty_full`. The monitored signals do not establish which loads are physically backed up.

At the summerhouse, backup power discussions focused on keeping Starlink Mini, Raspberry Pi, essential WiFi APs and remote monitoring systems operational during a power outage, rather than powering the entire property.

### Goal Zero Yeti 1500X

The Yeti is registered in Værksted. Verify physical cabling and the cause of any loss of input power before treating it as a property-wide outage.

### Yeti outage notifications

The [Yeti automation](sommerhus-yeti-alerts.yaml) targets `notify.mobile_app_tobiass_iphone_2` and requires `input_select.sommerhus_yeti_alert_stage` to remember the alert stage (`normal`, `outage` or `critical`) across runs.

The automation checks sensor changes, 60 seconds of lost input, startup, automation reload and every minute. With the helper available it records the last successfully requested alert stage and checks restoration independently of the original run. Push delivery requires HA and internet access. Expected behavior:

1. When `binary_sensor.vaerksted_yeti_input_detected` stays `off` continuously for 60 seconds, send a normal outage notification. A zero-watt input reading alone is insufficient: the Yeti has reported 0 W with input detected.
2. If input is still absent and `sensor.vaerksted_yeti_state_of_charge_percent` is below 60%, send one critical alert per outage. This includes an already-low battery at the end of the first minute. Missing charge data does not count as low.
3. When input returns to `on`, send a normal restoration notification, whether or not the critical threshold was reached.

**Previous version:** On 21 December input loss triggered at 17:22:15 Danish time. The trace showed a normal push at 17:23:15 targeting the old phone. The target was subsequently corrected. The waiting run was canceled at 17:26:58. Input returned at 17:45:17 and Home Assistant never called the restoration action.

Distinguish:
- Mains input lost: possible utility outage.
- Battery discharging: backup power being used.
- Falling SoC: remaining runtime decreasing.
- HA unreachable: possible power, internet or HA failure.
- Starlink unreachable: possible internet or power failure.
- Individual unavailable device: possible local device/integration failure.

An unavailable individual device must not automatically be interpreted as a property-wide power outage.

## 15. Backups and maintenance

### Backups

Verified 21 December 2026: both backup managers reported a successful automatic backup on 21 December and the next scheduled backup on 22 December. AWS S3 is loaded on both. These checks do not confirm off-site delivery, retention, encryption or restorability.

Automatic HA backups to Amazon S3 discussed. Objective: independent off-site recovery of both installations after hardware/storage failure or total loss, including automations, helpers, integrations, HA settings, dashboards and relevant add-on configuration. Verify backup configuration, frequency, retention and encryption. Do not include S3 credentials or HA tokens.

### Automatic updates

Verified 21 December 2026 on both installations:

- **09:00 daily:** `automation.home_assistant_safe_automatic_updates` checks Core and OS, requires at least three days since the update entity's last update, requests a backup and waits up to one hour for confirmation. OS installation may start only before 09:30 in that hour.
- **13:00 daily:** `automation.hacs_safe_automatic_updates` uses a seven-day threshold and waits up to 30 minutes per update. Its `hacs` lookup returned no update entities on either system. `marketplace` currently lists Remote Home-Assistant, HeishaMon and Easee at the main house, and Remote Home-Assistant and SmartIR at the summerhouse. These are registered targets, not necessarily pending updates.

Keep installations reasonably current without unnecessary operational risk. Inspect current policies/cadence, especially Core, HA OS, Supervisor, HACS integrations, HeishaMon, Tailscale, SmartIR, Matter and Thread. Be cautious about changes requiring physical intervention at unoccupied summerhouse.

### Weekly host reboots

Verified through `ha-home-admin` and `ha-sommerhus-admin` on 21 December 2026: the main house and summerhouse each have an enabled **Home Assistant - weekly restart** automation (`automation.home_assistant_weekly_restart`). Each runs independently on Sundays at 16:00 Danish local time (`Europe/Copenhagen`).

Both automations create a persistent notification and then call `hassio.host_reboot` to reboot the entire host, including Home Assistant Core and add-ons. The earlier proposal for a daily 07:00 summerhouse reboot was not applied to this automation. The check confirmed the saved configurations; successful execution of the new reboot action remains unverified.

The main house also lists `automation.home_assistant_weekly_restart_2` as unavailable. MCP returned no configuration for it. Its origin is unknown.

### Recovery design

Consider HA restart, Raspberry Pi reboot, complete outage, internet interruption, MQTT failure, integration becoming unavailable, plan expiry, physical manual operation and software update. Where appropriate, reconcile desired and actual state upon recovery instead of relying exclusively on future triggers.

## 16. Additional smart-home equipment

### IKEA GRILLPLATS smart plugs

Matter-compatible smart plugs discussed for local control and electricity-price-based switching. Historical goal: switch a main-house plug based on electricity prices, originally considered controlling it from the summerhouse Pi. With independent HA instances, main-house local control is a more appropriate design. Verify installed plugs, connected equipment and actual rules.

### Somfy exterior screens / TaHoma

Discussed for summerhouse. Actual installed model and integration status unknown. Potential future use: shading, indoor temperature management and remote operation. Do not assume installed or automations exist.

### Motion-controlled lighting

Movement should switch on lights. Rooms, sensors, entities, timeout and brightness conditions are not established. Inspect current automation before changing.

## 17. Wood-burning stoves and heating distribution

Both houses have wood-burning stoves.

Main house: living-room stove against shared bedroom wall, approximately 30 cm thick, described as wooden construction. The stove's back stays relatively cool. Considered fan to move cooler air toward/behind the stove to encourage warm-air circulation. Physical heating consideration, not confirmed HA automation. Warm living room does not imply other rooms are adequately heated.

Summerhouse: VARDE Shape 2 AIR and VARDE Aura 1 were discussed; exact installed model unknown. Supplemental heat while occupied; air-to-air heat pump remains the main automated heating source when unoccupied.

## 18. Security and owner preferences

- Local-first and open-protocol preference; some integrations such as Easee and vehicle connectivity may necessarily be cloud-dependent.
- No unnecessary public exposure, internet dependency, insecure shortcuts or cross-property entity sharing.
- Treat MCP write access as production infrastructure access.
- Keep secrets out of skill documentation.
- Simple/maintainable solutions; avoid needless helpers or abstraction.
- Shift flexible energy consumption to cheaper periods while protecting comfort.
- Persistent planner/executor design where useful.
- Explicit fallbacks; no indefinite temporary modes.
- Manual overrides and automatic override reset after exceptional situations.
- Hardware-aware control, including compressor operation and real device capabilities.
- Property independence, observable failures, recovery procedures.
- Clean Apple Home interface for household members.

## 19. Automation intention catalogue

These names describe functional areas, not necessarily separate automations or exact installed names.

| Property | Area | Purpose |
|---|---|---|
| Main | DHW price planner | Calculate cost-effective water heating periods |
| Main | DHW controller | Execute plan and maintain adequate tank temperature |
| Main | Morning DHW | Ensure hot water for morning shower |
| Main | Comfort recovery | Restore hot water after substantial usage |
| Main | DHW fallback | Return to Eco when plan is stale |
| Main | Floor heating planner | Identify expensive electricity periods |
| Main | Floor heating controller | Apply Normal/Reduced compensation |
| Main | Compressor protection | Avoid interrupting active floor-heating cycles |
| Main | Floor heating fallback | Return to Normal after plan expiry |
| Main | Easee planner | Select cheapest three hours of charging |
| Main | Easee follower | Enable/disable charger according to stored plan |
| Main | Charge Now | Immediate charging irrespective of price |
| Main | Override reset | Restore smart charging after unplugging |
| Main | Morning charging | Maintain grid availability for charging/preheat |
| Main | Škoda preheating | Warm car before departure when cold |
| Main | Škoda defrost | Defrost car in colder conditions |
| Summerhouse | Heat pump control | SmartIR/BroadLink heating commands |
| Summerhouse | Minimum temperature | Maintain suitable indoor temperature when unoccupied |
| Summerhouse | Temperature monitoring | Enabled: hourly alerts below 10°C, critical below 5°C in four rooms. Pending: recovery at 10°C |
| Summerhouse | Humidity monitoring | Monitor building/moisture conditions |
| Summerhouse | Remote heating | Convenient preheat and adjustment before arrival |
| Summerhouse | Power monitoring | Yeti input loss, critical battery below 60% during an outage, and restoration |
| Summerhouse | Leak detected and cleared | Enabled: bathroom, kitchen dishwasher and kitchen sink; critical reminders every 15 minutes while wet |
| Summerhouse | Sensor connectivity | Enabled: seven sensors, immediate alerts and daily 10:00 reminders with persistent per-sensor records |
| Summerhouse | Weekly iPhone notification test | Enabled: normal push every Monday at 12:10 Danish time |
| Both | Apple Home | Simple family controls |
| Both | Remote access | Private Tailscale connectivity |
| Both | Backups | Preserve configuration for disaster recovery |
| Both | Updates | Maintain software without unnecessary disruption |
| Both | Weekly host reboot | Notify and reboot each host on Sunday at 16:00 local time |

## 20. Initial MCP discovery checklist

### Infrastructure
- [x] HA versions and installation types (21 December 2026)
- [ ] Installed add-ons and HACS integrations
- [ ] Device/entity registries
- [ ] Areas and rooms
- [ ] Current network-related configuration

### Heating
- [ ] Exact Panasonic model/configuration
- [ ] Current DHW mode names and targets
- [ ] Comfort recovery triggers and thresholds
- [ ] Floor heating compensation and compressor-status entities
- [ ] Current summerhouse temperature strategy
- [ ] SmartIR/BroadLink configuration and actual capabilities

### Electricity and vehicle
- [ ] Effective electricity-price calculation and data source
- [x] Easee planning and morning availability windows (saved logic)
- [x] Override behavior and reset (saved logic)
- [ ] Škoda climate and defrost entities

### Resilience and maintenance
- [ ] Backup schedules and retention
- [ ] Automatic-update policies
- [x] Weekly host reboot schedules and actions on both installations (section 15)
- [x] Power outage triggers and notification targets
- [x] Leak detector coverage and new iPhone normal test push
- [ ] Verify automated notifications and critical sound on the new iPhone
- [x] Confirm installation of the daily leak detector connectivity check
- [ ] Handling unavailable devices
- [ ] Restart/recovery logic

### Other equipment
- [ ] Matter and Thread network configuration
- [ ] HomeKit Bridge entity selection
- [ ] Somfy integration status
- [ ] IKEA plugs and sensors
- [ ] Motion lighting

## 21. Suggested skill structure

This Markdown file can be used directly as a single reference or split into:

- SKILL.md — Core instructions and operating principles
- references/architecture.md — Overall design philosophy
- references/main-house.md — Ølstykke hardware and integrations
- references/summerhouse.md — Vellerup hardware and integrations
- references/heating.md — DHW, floor heating and summerhouse climate
- references/energy-and-ev.md — Electricity prices, Easee and Škoda
- references/network-and-reliability.md — Tailscale, Apple Home, backup and outage handling
- references/known-issues.md — Historical problems and troubleshooting context

No scripts directory is needed: the live HA installations are the source of truth for automation code.

## 22. Completeness and verification

This document combines historical design discussions with selected live MCP checks. It is a partial inventory. Verify historical model numbers, entity IDs, temperatures, schedules, networking settings, integration details and devices against MCP. In particular, DHW modes evolved, morning charging boundaries changed, and some Matter, Thread, Somfy, power resilience and backup infrastructure was discussed without confirmation of implementation. Recommendations about resilience and future architecture are design guidance, not confirmed configuration.
