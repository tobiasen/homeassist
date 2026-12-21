# Home Assistant – Personal Infrastructure Knowledge Base

Knowledge snapshot: 21 December 2026

This document is reference material for an OpenAI skill connected to the owner's two Home Assistant installations via MCP. It explains the architecture, equipment, preferences, historical decisions and intentions behind automations. It does not include automation scripts, YAML configurations or credentials.

The live Home Assistant installations are the authoritative source for current implementation, entity IDs and device states. Dated verification notes identify settings checked through MCP. Verify historical settings and discussed plans before relying on them.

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

Do not modify automations, change configurations, restart systems or operate physical equipment without an explicit request from the owner. When implementing an authorized change, preserve unrelated behavior, explain material design decisions and verify results where possible. Do not store credentials or access tokens in the skill.

The owner is technically experienced. Communicate directly, using precise technical terminology without unnecessary explanations of basic networking, AWS, software engineering, MQTT or distributed systems.

## 3. Main house – Ølstykke

### Building characteristics

Built in 2020; well insulated, with significant thermal inertia. Panasonic Aquarea air-to-water heat pump serves underfloor heating and domestic hot water (DHW). Temporary reductions in heating output during expensive electricity periods generally need not immediately affect indoor comfort. A wood-burning stove provides supplementary heating.

### Panasonic Aquarea and HeishaMon

- Historical model reference: WH-UX09HE8, H-generation, 9 kW, three-phase. Verify model and physical configuration: historical descriptions have referred to both split and monoblock setups.
- HeishaMon Large v6, connected to the Panasonic CN-CNT interface, supplies local monitoring and control.
- Local communication includes MQTT; Home Assistant integration is intended to avoid Panasonic cloud dependency. Wired connectivity was discussed.
- Inspect current compressor status, operating mode, DHW temperature and target, outdoor temperature, heating compensation and power-consumption entities.
- Panasonic's own controller remains responsible for underlying equipment operation and protection; HA provides higher-level optimization.

## 4. Domestic hot water optimization

### Objectives

Ensure sufficient hot water for normal household use, shift heating to inexpensive electricity periods and avoid maintaining unnecessary tank temperatures during expensive periods. Comfort takes priority over small electricity savings. The usual weekday shower historically occurs around 06:30; the desired readiness time was 06:15.

### Historical modes and electricity-price strategy

| Historical mode | Target | Price periods | Intention |
|---|---:|---|---|
| Performance / Power | 55°C | Cheapest 25% | Store additional thermal energy |
| Eco | 49°C | Middle 50% | Normal operation and safe fallback |
| Super Eco | 42°C | Most expensive 25% | Reduce heating during expensive periods |

A later controller used ECO, POWER and COMFORT. Do not assume the terminology maps directly onto older settings. Verify current thresholds and rules through MCP. The tank effectively serves as a small thermal battery.

### Morning hot water

Historical logic selected the cheapest contiguous 90-minute period between midnight and 06:15. Unnecessary overnight reheating outside the selected period was discouraged. Morning recovery between 05:00 and 06:15 was designed to trigger if tank temperature fell below 45°C. The intention is a reliable morning shower without repeatedly reheating all night.

### Comfort recovery

A later version introduced comfort recovery after substantial hot water consumption, e.g. showers. Restore adequate hot water rather than blindly follow price optimization when the tank is depleted, then return to normal price-based operation. Retrieve exact triggers, target and duration from live automations.

### Extreme outdoor temperatures

Historical requirement: use Super Eco below −15°C outdoors. Likely intent: reduce competition between hot water generation and space heating during extreme cold. Verify whether still active and how this interacts with comfort recovery.

### Fail-safe

- Do not let stale electricity-price schedules leave the heat pump indefinitely in a temporary mode.
- Fall back to Eco when the schedule is no longer valid.
- Historical logic included an explicit Eco transition at the end of the cached schedule and a stale-data threshold of around 25 hours.
- Continue Eco until a valid new schedule becomes available.

## 5. Underfloor heating optimization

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

Historical planned period ended at 06:00, followed by always-enabled 06:00–10:00. Later discussions referred to being ready by 07:00, cheap charging typically around 01:00, and always enabling 07:00–10:00. Verify current boundaries.

The morning always-enabled period allows completion of charging and lets cabin preheating or battery conditioning draw grid electricity where supported without the owner having to think about the price optimizer.

### Charge Now override

Manual override enables immediate charging regardless of price. Historically stays active until manually disabled or the vehicle is unplugged; unplugging resets it so the next session resumes optimization. Intended to be exposed through an easy interface such as Apple Home.

### Historical entity IDs (verify live)

| Entity | Purpose |
|---|---|
| `sensor.ehavczhr_status` | Charger status |
| `switch.ehavczhr_charger_enabled` | Enable/disable charger |
| `sensor.ehavczhr_session_energy` | Session energy |
| `input_boolean.easee_charge_now` | Manual override |
| `input_text.easee_cheap_charge_plan` | Stored charging plan |

### Known issue: conflicting schedules

Easee app's native schedule previously prevented charging even when HA enabled the charger. When debugging, check HA plan/override, charger enabled state, Easee app schedule, Škoda native schedule and charge limit, physical connection and vehicle power request, and integration state. Ideally HA is the single authority for price-based charging. Do not treat unknown or unavailable charger states as confirmed operational states.

## 8. Škoda climate automation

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

Second option explored specifically to reuse existing Apple Home infrastructure. Verify actual implementation and avoid duplicate accessory exposure through multiple bridges.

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

HACS installed on both installations. Remote Home-Assistant integration discussed for selective import of summerhouse entities into main house. Do not replicate everything or make essential local operation depend on the other property. Cross-property integration should serve visibility, convenience and coordination. Verify which integration is actually running.

## 14. Power resilience and outage monitoring

At the summerhouse, backup power discussions focused on keeping Starlink Mini, Raspberry Pi, essential WiFi APs and remote monitoring systems operational during a power outage, rather than powering the entire property.

### Goal Zero Yeti 1500X

Portable battery power station. HA integration and power-outage monitoring discussed. Verify actual location, available entities and integration. Relevant data may include state of charge, input/output power, charging state and remaining runtime.

### Outage notification intention

Send a phone notification when mains power is lost, while HA and internet still operate from backup power.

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

Automatic HA backups to Amazon S3 discussed. Objective: independent off-site recovery of both installations after hardware/storage failure or total loss, including automations, helpers, integrations, HA settings, dashboards and relevant add-on configuration. Verify backup configuration, frequency, retention and encryption. Do not include S3 credentials or HA tokens.

### Automatic updates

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
| Summerhouse | Temperature monitoring | Verify indoor conditions remotely |
| Summerhouse | Humidity monitoring | Monitor building/moisture conditions |
| Summerhouse | Remote heating | Convenient preheat and adjustment before arrival |
| Summerhouse | Power monitoring | Detect mains loss while backup power is available |
| Both | Apple Home | Simple family controls |
| Both | Remote access | Private Tailscale connectivity |
| Both | Backups | Preserve configuration for disaster recovery |
| Both | Updates | Maintain software without unnecessary disruption |
| Both | Weekly host reboot | Notify and reboot each host on Sunday at 16:00 local time |

## 20. Initial MCP discovery checklist

### Infrastructure
- [ ] HA versions and installation types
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
- [ ] Easee planning and morning availability windows
- [ ] Override behavior and reset
- [ ] Škoda climate and defrost entities

### Resilience and maintenance
- [ ] Backup schedules and retention
- [ ] Automatic-update policies
- [x] Weekly host reboot schedules and actions on both installations (section 15)
- [ ] Power outage triggers and notification targets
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
