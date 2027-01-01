'use strict'
// Button positions measured on the original Phone layout.
const walkthrough={
  "steps": {
    "setup": [
      [
        "setup",
        "Start the five steps",
        "Use /wuber setup or Help → Set up Wuber. Phone is selected here. Next keeps it.",
        [
          26,
          501,
          324,
          44
        ]
      ],
      [
        "setup-quiet",
        "Check for Quiet mode",
        "In this example Quiet is on. Turn it off here to restore motion. Do not disturb stays as you set it.",
        [
          26,
          270,
          324,
          38
        ]
      ],
      [
        "appearance",
        "Preview motion",
        "Full rotates the portal. Reduced fades it. Off keeps it still.",
        [
          26,
          318,
          157,
          66
        ]
      ],
      [
        "spin",
        "Move on to Ride",
        "The preview is local. Tap Next to compare two sample waits.",
        [
          136,
          501,
          214,
          44
        ]
      ],
      [
        "sample-ride",
        "Pick a nine-minute wait",
        "The example starts at three minutes. Select 9 min to move the clock hand.",
        [
          191,
          307,
          156,
          34
        ]
      ],
      [
        "sample-long",
        "Read the hand",
        "The hand points to nine minutes. No request went out.",
        [
          136,
          501,
          214,
          44
        ]
      ],
      [
        "sample-drive",
        "Try the queue",
        "Two riders ahead plus your summon means nine minutes at this pace. Subtract a rider.",
        [
          216,
          186,
          40,
          42
        ]
      ],
      [
        "sample-queue",
        "Compare the new wait",
        "One ahead means six minutes including you. Your real queue has not changed.",
        [
          136,
          501,
          214,
          44
        ]
      ],
      [
        "sample-practice",
        "Finish or take a lesson",
        "In WoW, Pickup lesson starts a solo ride. Done returns to Wuber. Use Help to replay setup.",
        [
          136,
          501,
          214,
          44
        ]
      ]
    ],
    "rider": [
      [
        "home",
        "Join the test channel",
        "Use /wuber network Ratchet with a willing Warlock. Join makes your character visible in the channel.",
        [
          234,
          403,
          110,
          37
        ]
      ],
      [
        "ready",
        "Find drivers",
        "The channel sees your destination. Ready drivers can reply for ten seconds.",
        [
          143,
          227,
          90,
          93
        ]
      ],
      [
        "drivers",
        "Review the selected driver",
        "Brenna estimates nine minutes. Tap One click to change to Draft.",
        [
          244,
          88,
          106,
          36
        ]
      ],
      [
        "draft-mode",
        "Prepare a whisper",
        "In Draft mode, Request fills in WoW chat. You choose whether to send.",
        [
          112,
          466,
          238,
          48
        ]
      ],
      [
        "draft",
        "Review before sending",
        "In chat, Enter sends and Escape discards. Back to drivers returns to the list.",
        [
          146,
          466,
          204,
          48
        ]
      ],
      [
        "draft-mode",
        "Return to One click",
        "Discard the draft in chat first. Tap Draft to return to One click. Wait for the cooldown before you ask again.",
        [
          244,
          88,
          106,
          36
        ]
      ],
      [
        "drivers",
        "Request a summon",
        "Check Brenna’s nine-minute estimate. In One click mode, Request attempts one whisper to the selected driver.",
        [
          112,
          466,
          238,
          48
        ]
      ],
      [
        "asked",
        "Check your WoW chat",
        "The tick confirms the matching outgoing whisper. Watch chat for a reply. Done clears this receipt.",
        [
          26,
          466,
          108,
          48
        ]
      ]
    ],
    "driver": [
      [
        "duty",
        "Join as a Warlock",
        "Use /wuber duty Ratchet. Join the shared channel and verify your summon point.",
        [
          234,
          405,
          110,
          37
        ]
      ],
      [
        "joined",
        "Count the first rider",
        "Adjust riders ahead. Include only people already waiting.",
        [
          74,
          220,
          38,
          42
        ]
      ],
      [
        "queue-one",
        "Add a second rider",
        "The estimate includes the next rider’s own summon.",
        [
          74,
          220,
          38,
          42
        ]
      ],
      [
        "queue-two",
        "Set your pace",
        "Increase the pace to three minutes per summon.",
        [
          306,
          220,
          38,
          42
        ]
      ],
      [
        "pace",
        "Check readiness",
        "Confirm the location, a Soul Shard and two helpers. The estimate is nine minutes.",
        [
          26,
          334,
          324,
          58
        ]
      ],
      [
        "confirmed",
        "Go online",
        "A shift can run for up to 15 minutes. Keep Wuber open.",
        [
          26,
          466,
          324,
          48
        ]
      ],
      [
        "incoming",
        "Answer a rider",
        "Accept drafts a reply. In WoW chat, press Enter to send it or Escape to cancel.",
        [
          188,
          290,
          80,
          36
        ]
      ],
      [
        "replied",
        "Add to line",
        "After replying, add the rider once. Invitations and summons are manual.",
        [
          188,
          290,
          80,
          36
        ]
      ],
      [
        "added",
        "Update the queue",
        "After a pickup, One rider done reduces your next estimate by three minutes.",
        [
          142,
          466,
          208,
          48
        ]
      ],
      [
        "reduced",
        "Finish another pickup",
        "Two riders remain. Press One rider done after the next pickup to bring the estimate down to six minutes.",
        [
          142,
          466,
          208,
          48
        ]
      ],
      [
        "saved",
        "Pause requests",
        "Busy pauses matches and clears the inbox. Your shift clock keeps running.",
        [
          110,
          237,
          75,
          34
        ]
      ],
      [
        "paused",
        "End the shift",
        "End shift takes you offline. The test channel is separate.",
        [
          26,
          466,
          104,
          48
        ]
      ],
      [
        "summary",
        "Read your summary",
        "Done closes the summary. To leave the channel type /leave WuberRX3PvE.",
        [
          26,
          466,
          104,
          48
        ]
      ]
    ],
    "eats": [
      [
        "home",
        "Open Wuber Eats",
        "Use the Eats sign or type /wuber eats for the practice tray.",
        [
          277,
          581,
          89,
          51
        ]
      ],
      [
        "eats",
        "Choose the practice Mage",
        "Tap the simulated listing. The player test is separate.",
        [
          26,
          360,
          324,
          64
        ]
      ],
      [
        "eats-order",
        "Add food",
        "The tray starts with one stack of water. Press plus to add a stack of food.",
        [
          306,
          216,
          38,
          40
        ]
      ],
      [
        "eats-both",
        "Check the total",
        "Two stacks cost 30 practice silver. Order opens a sample receipt.",
        [
          26,
          466,
          324,
          48
        ]
      ],
      [
        "eats-receipt",
        "Finish the order",
        "Done clears the tray. No whisper, trade, payment or trip note was created.",
        [
          156,
          466,
          194,
          48
        ]
      ],
      [
        "eats",
        "Check your supplies",
        "The bag checklist is separate from practice. Open it to see your own food and water.",
        [
          26,
          466,
          324,
          40
        ]
      ],
      [
        "bags",
        "Check individual items",
        "Items and stacks shows supported supplies and partial stacks in your bags.",
        [
          210,
          90,
          140,
          32
        ]
      ]
    ]
  },
  "cuts": {
    "wide": {
      "file": "Setup",
      "title": "Set up Wuber",
      "detail": "37.5 seconds · Landscape · Silent with captions",
      "portrait": false,
      "role": "setup",
      "chapters": [
        [
          0,
          "Choose a layout"
        ],
        [
          3.5,
          "Try Window"
        ],
        [
          6.5,
          "Keep your settings"
        ],
        [
          9,
          "Check Quiet mode"
        ],
        [
          13.5,
          "Preview motion"
        ],
        [
          16.5,
          "Watch the portal"
        ],
        [
          19,
          "Read the clock"
        ],
        [
          22,
          "Compare the wait"
        ],
        [
          24.5,
          "Try the queue"
        ],
        [
          28,
          "See the change"
        ],
        [
          30.5,
          "Practise or finish"
        ],
        [
          34.5,
          "Replay any time"
        ]
      ],
      "lines": [
        [
          0,
          "Open /wuber setup. The selected layout is marked In use."
        ],
        [
          3.5,
          "Window puts the tabs at the top. Choose Phone to switch back."
        ],
        [
          6.5,
          "Next keeps your choice. Skip leaves setup at any time."
        ],
        [
          9,
          "Quiet stops every animation. Resume here to keep your other settings."
        ],
        [
          13.5,
          "Choose Full and press Preview motion. The portal should spin."
        ],
        [
          16.5,
          "Reduced fades the portal. Off leaves it still."
        ],
        [
          19,
          "Select 9 min to see where the hand points."
        ],
        [
          22,
          "The sample clock shows minutes. No search is sent."
        ],
        [
          24.5,
          "Two riders ahead plus your summon at three minutes each gives nine minutes."
        ],
        [
          28,
          "One fewer rider brings the sample wait down to six minutes."
        ],
        [
          30.5,
          "Pickup lesson starts a solo ride. Done returns to Wuber."
        ],
        [
          34.5,
          "Use Help, then Set up Wuber. Or type /wuber setup."
        ]
      ],
      "localTrack": "WEBVTT\n\n1\n00:00:00.000 --> 00:00:03.499 line:17% position:24% size:46%\nOpen /wuber setup. The\nselected layout is marked In\nuse.\n\n2\n00:00:03.500 --> 00:00:06.499 line:17% position:24% size:46%\nWindow puts the tabs at the\ntop. Choose Phone to switch\nback.\n\n3\n00:00:06.500 --> 00:00:08.999 line:17% position:24% size:46%\nNext keeps your choice. Skip\nleaves setup at any time.\n\n4\n00:00:09.000 --> 00:00:13.499 line:17% position:24% size:46%\nQuiet stops every animation.\nResume here to keep your other\nsettings.\n\n5\n00:00:13.500 --> 00:00:16.499 line:17% position:24% size:46%\nChoose Full and press Preview\nmotion. The portal should\nspin.\n\n6\n00:00:16.500 --> 00:00:18.999 line:17% position:24% size:46%\nReduced fades the portal. Off\nleaves it still.\n\n7\n00:00:19.000 --> 00:00:21.999 line:17% position:24% size:46%\nSelect 9 min to see where the\nhand points.\n\n8\n00:00:22.000 --> 00:00:24.499 line:17% position:24% size:46%\nThe sample clock shows\nminutes. No search is sent.\n\n9\n00:00:24.500 --> 00:00:27.999 line:17% position:24% size:46%\nTwo riders ahead plus your\nsummon at three minutes each\ngives nine minutes.\n\n10\n00:00:28.000 --> 00:00:30.499 line:17% position:24% size:46%\nOne fewer rider brings the\nsample wait down to six\nminutes.\n\n11\n00:00:30.500 --> 00:00:34.499 line:17% position:24% size:46%\nPickup lesson starts a solo\nride. Done returns to Wuber.\n\n12\n00:00:34.500 --> 00:00:37.500 line:17% position:24% size:46%\nUse Help, then Set up Wuber.\nOr type /wuber setup.\n\n"
    },
    "short": {
      "file": "Ride",
      "title": "Find a driver on Phone",
      "detail": "22 seconds · Vertical · Silent with captions",
      "portrait": true,
      "role": "rider",
      "chapters": [
        [
          0,
          "Join the channel"
        ],
        [
          4,
          "Ask for a ride"
        ],
        [
          7.5,
          "Wait for replies"
        ],
        [
          9.5,
          "Compare waits"
        ],
        [
          13.5,
          "Check the name"
        ],
        [
          17.5,
          "Watch WoW chat"
        ]
      ],
      "lines": [
        [
          0,
          "Type /wuber network Ratchet. Join makes your name visible to channel members."
        ],
        [
          4,
          "Find drivers shares your destination with the channel."
        ],
        [
          7.5,
          "Drivers have ten seconds to reply. No ride is booked."
        ],
        [
          9.5,
          "The clock shows wait times. Tap the second row to pick a driver."
        ],
        [
          13.5,
          "Brenna estimates nine minutes. One click sends a whisper to this driver."
        ],
        [
          17.5,
          "The tick records your outgoing whisper. Wait for the driver to reply and invite you."
        ]
      ],
      "localTrack": "WEBVTT\n\n1\n00:00:00.000 --> 00:00:03.999 line:1% position:50% size:96%\nType /wuber network Ratchet. Join\nmakes your name visible to channel\nmembers.\n\n2\n00:00:04.000 --> 00:00:07.499 line:1% position:50% size:96%\nFind drivers shares your\ndestination with the channel.\n\n3\n00:00:07.500 --> 00:00:09.499 line:1% position:50% size:96%\nDrivers have ten seconds to reply.\nNo ride is booked.\n\n4\n00:00:09.500 --> 00:00:13.499 line:1% position:50% size:96%\nThe clock shows wait times. Tap\nthe second row to pick a driver.\n\n5\n00:00:13.500 --> 00:00:17.499 line:1% position:50% size:96%\nBrenna estimates nine minutes. One\nclick sends a whisper to this\ndriver.\n\n6\n00:00:17.500 --> 00:00:22.000 line:1% position:50% size:96%\nThe tick records your outgoing\nwhisper. Wait for the driver to\nreply and invite you.\n\n"
    },
    "window": {
      "file": "Window",
      "title": "Compare drivers in Window",
      "detail": "22 seconds · Landscape · Silent with captions",
      "portrait": false,
      "role": "rider",
      "chapters": [
        [
          0,
          "Join the channel"
        ],
        [
          4,
          "Ask for a ride"
        ],
        [
          7.5,
          "Wait for replies"
        ],
        [
          9.5,
          "Compare waits"
        ],
        [
          13.5,
          "Check the name"
        ],
        [
          17.5,
          "Watch WoW chat"
        ]
      ],
      "lines": [
        [
          0,
          "Type /wuber network Ratchet. Join makes your name visible to channel members."
        ],
        [
          4,
          "Find drivers shares your destination with the channel."
        ],
        [
          7.5,
          "Drivers have ten seconds to reply. No ride is booked."
        ],
        [
          9.5,
          "Each block is a summon. Gold marks yours. Compare the second row."
        ],
        [
          13.5,
          "Brenna estimates nine minutes. One click sends a whisper to this driver."
        ],
        [
          17.5,
          "The tick records your outgoing whisper. Wait for the driver to reply and invite you."
        ]
      ],
      "localTrack": "WEBVTT\n\n1\n00:00:00.000 --> 00:00:03.999 line:17% position:24% size:46%\nType /wuber network Ratchet.\nJoin makes your name visible\nto channel members.\n\n2\n00:00:04.000 --> 00:00:07.499 line:17% position:24% size:46%\nFind drivers shares your\ndestination with the channel.\n\n3\n00:00:07.500 --> 00:00:09.499 line:17% position:24% size:46%\nDrivers have ten seconds to\nreply. No ride is booked.\n\n4\n00:00:09.500 --> 00:00:13.499 line:17% position:24% size:46%\nEach block is a summon. Gold\nmarks yours. Compare the\nsecond row.\n\n5\n00:00:13.500 --> 00:00:17.499 line:17% position:24% size:46%\nBrenna estimates nine minutes.\nOne click sends a whisper to\nthis driver.\n\n6\n00:00:17.500 --> 00:00:22.000 line:17% position:24% size:46%\nThe tick records your outgoing\nwhisper. Wait for the driver\nto reply and invite you.\n\n"
    },
    "driver": {
      "file": "Drive",
      "title": "Run a driver shift",
      "detail": "32 seconds · Landscape · Silent with captions",
      "portrait": false,
      "role": "driver",
      "chapters": [
        [
          0,
          "Start a shift"
        ],
        [
          4,
          "Set your queue"
        ],
        [
          7,
          "Add a second rider"
        ],
        [
          9,
          "Set your pace"
        ],
        [
          12,
          "Check readiness"
        ],
        [
          16,
          "Go online"
        ],
        [
          19,
          "Update your line"
        ],
        [
          23,
          "Pause replies"
        ],
        [
          26,
          "End the shift"
        ],
        [
          29,
          "Check the summary"
        ]
      ],
      "lines": [
        [
          0,
          "Use /wuber duty Ratchet. Join the shared test channel."
        ],
        [
          4,
          "Use plus for each rider already ahead."
        ],
        [
          7,
          "Count the two riders already waiting."
        ],
        [
          9,
          "Raise the time per summon to three minutes."
        ],
        [
          12,
          "Confirm the summon location, a Soul Shard and two helpers."
        ],
        [
          16,
          "You are offering a nine-minute wait for the next rider."
        ],
        [
          19,
          "After a summon, press One rider done to reduce the wait."
        ],
        [
          23,
          "Busy pauses new replies. The shift clock keeps running."
        ],
        [
          26,
          "End shift takes you offline and shows your summary."
        ],
        [
          29,
          "Leaving the shared channel is separate. Use /leave WuberRX3PvE."
        ]
      ],
      "localTrack": "WEBVTT\n\n1\n00:00:00.000 --> 00:00:03.999 line:17% position:24% size:46%\nUse /wuber duty Ratchet. Join\nthe shared test channel.\n\n2\n00:00:04.000 --> 00:00:06.999 line:17% position:24% size:46%\nUse plus for each rider\nalready ahead.\n\n3\n00:00:07.000 --> 00:00:08.999 line:17% position:24% size:46%\nCount the two riders already\nwaiting.\n\n4\n00:00:09.000 --> 00:00:11.999 line:17% position:24% size:46%\nRaise the time per summon to\nthree minutes.\n\n5\n00:00:12.000 --> 00:00:15.999 line:17% position:24% size:46%\nConfirm the summon location, a\nSoul Shard and two helpers.\n\n6\n00:00:16.000 --> 00:00:18.999 line:17% position:24% size:46%\nYou are offering a nine-minute\nwait for the next rider.\n\n7\n00:00:19.000 --> 00:00:22.999 line:17% position:24% size:46%\nAfter a summon, press One\nrider done to reduce the wait.\n\n8\n00:00:23.000 --> 00:00:25.999 line:17% position:24% size:46%\nBusy pauses new replies. The\nshift clock keeps running.\n\n9\n00:00:26.000 --> 00:00:28.999 line:17% position:24% size:46%\nEnd shift takes you offline\nand shows your summary.\n\n10\n00:00:29.000 --> 00:00:32.000 line:17% position:24% size:46%\nLeaving the shared channel is\nseparate. Use /leave\nWuberRX3PvE.\n\n"
    },
    "tour": {
      "file": "Practice",
      "title": "Take a practice ride",
      "detail": "51 seconds · Vertical · Silent with captions",
      "portrait": true,
      "role": "practice",
      "chapters": [
        [
          0,
          "Choose a landing"
        ],
        [
          4,
          "Check the fare"
        ],
        [
          7.5,
          "Accept the invitation"
        ],
        [
          11,
          "Follow the flight"
        ],
        [
          21,
          "Track the route"
        ],
        [
          30,
          "Wait for the portal"
        ],
        [
          35,
          "Check the summon"
        ],
        [
          38,
          "Confirm Ironforge"
        ],
        [
          41,
          "Enter the fare"
        ],
        [
          45,
          "Check the amount"
        ],
        [
          48,
          "Finish the lesson"
        ]
      ],
      "lines": [
        [
          0,
          "Type /wuber practice. Choose Ironforge for two practice gold."
        ],
        [
          4,
          "Confirm the pickup once. Wait for the next button to become ready."
        ],
        [
          7.5,
          "Accept the simulated invitation to start the flight."
        ],
        [
          11,
          "The driver travels to the summon point. Let the flight play."
        ],
        [
          21,
          "The dotted line shows the route. Pause flight freezes the scene."
        ],
        [
          30,
          "Watch for two helpers and Portal ready before you continue."
        ],
        [
          35,
          "Check the summon to see where you will land."
        ],
        [
          38,
          "Accept the summon after checking the destination."
        ],
        [
          41,
          "Type 2 in the gold field. The lesson never touches your real gold."
        ],
        [
          45,
          "Press Check practice trade to compare the amount with the fare."
        ],
        [
          48,
          "No gold changed hands and no trip was saved."
        ]
      ],
      "localTrack": "WEBVTT\n\n1\n00:00:00.000 --> 00:00:03.999 line:1% position:50% size:96%\nType /wuber practice. Choose\nIronforge for two practice gold.\n\n2\n00:00:04.000 --> 00:00:07.499 line:1% position:50% size:96%\nConfirm the pickup once. Wait for\nthe next button to become ready.\n\n3\n00:00:07.500 --> 00:00:10.999 line:1% position:50% size:96%\nAccept the simulated invitation to\nstart the flight.\n\n4\n00:00:11.000 --> 00:00:20.999 line:1% position:50% size:96%\nThe driver travels to the summon\npoint. Let the flight play.\n\n5\n00:00:21.000 --> 00:00:29.999 line:1% position:50% size:96%\nThe dotted line shows the route.\nPause flight freezes the scene.\n\n6\n00:00:30.000 --> 00:00:34.999 line:1% position:50% size:96%\nWatch for two helpers and Portal\nready before you continue.\n\n7\n00:00:35.000 --> 00:00:37.999 line:1% position:50% size:96%\nCheck the summon to see where you\nwill land.\n\n8\n00:00:38.000 --> 00:00:40.999 line:1% position:50% size:96%\nAccept the summon after checking\nthe destination.\n\n9\n00:00:41.000 --> 00:00:44.999 line:1% position:50% size:96%\nType 2 in the gold field. The\nlesson never touches your real\ngold.\n\n10\n00:00:45.000 --> 00:00:47.999 line:1% position:50% size:96%\nPress Check practice trade to\ncompare the amount with the fare.\n\n11\n00:00:48.000 --> 00:00:51.000 line:1% position:50% size:96%\nNo gold changed hands and no trip\nwas saved.\n\n"
    },
    "eats": {
      "file": "Eats",
      "title": "Build a practice order",
      "detail": "28 seconds · Vertical · Silent with captions",
      "portrait": true,
      "role": "eats",
      "chapters": [
        [
          0,
          "Try the tabs"
        ],
        [
          2.5,
          "Switch to Drive"
        ],
        [
          5,
          "Open Wuber Eats"
        ],
        [
          7.5,
          "Choose the Mage"
        ],
        [
          11,
          "Add food"
        ],
        [
          14,
          "Review your tray"
        ],
        [
          17.5,
          "Check the receipt"
        ],
        [
          21,
          "Check your bags"
        ],
        [
          24,
          "Plan a handoff"
        ]
      ],
      "lines": [
        [
          0,
          "On Phone, tap Trips to open your local journal."
        ],
        [
          2.5,
          "The tab icons play once when selected."
        ],
        [
          5,
          "Tap the Eats sign for a practice order."
        ],
        [
          7.5,
          "Use the simulated listing to build a tray."
        ],
        [
          11,
          "Press plus on the food row to add a stack."
        ],
        [
          14,
          "One water and one food cost 30 practice silver. Press Order."
        ],
        [
          17.5,
          "No whisper, trade or payment took place. Done clears the tray."
        ],
        [
          21,
          "Bag checklist is separate from the practice order."
        ],
        [
          24,
          "Use your own bag counts to plan a meeting. No request is sent."
        ]
      ],
      "localTrack": "WEBVTT\n\n1\n00:00:00.000 --> 00:00:02.499 line:1% position:50% size:96%\nOn Phone, tap Trips to open your\nlocal journal.\n\n2\n00:00:02.500 --> 00:00:04.999 line:1% position:50% size:96%\nThe tab icons play once when\nselected.\n\n3\n00:00:05.000 --> 00:00:07.499 line:1% position:50% size:96%\nTap the Eats sign for a practice\norder.\n\n4\n00:00:07.500 --> 00:00:10.999 line:1% position:50% size:96%\nUse the simulated listing to build\na tray.\n\n5\n00:00:11.000 --> 00:00:13.999 line:1% position:50% size:96%\nPress plus on the food row to add\na stack.\n\n6\n00:00:14.000 --> 00:00:17.499 line:1% position:50% size:96%\nOne water and one food cost 30\npractice silver. Press Order.\n\n7\n00:00:17.500 --> 00:00:20.999 line:1% position:50% size:96%\nNo whisper, trade or payment took\nplace. Done clears the tray.\n\n8\n00:00:21.000 --> 00:00:23.999 line:1% position:50% size:96%\nBag checklist is separate from the\npractice order.\n\n9\n00:00:24.000 --> 00:00:28.000 line:1% position:50% size:96%\nUse your own bag counts to plan a\nmeeting. No request is sent.\n\n"
    }
  }
}
