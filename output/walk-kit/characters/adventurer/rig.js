globalThis.adventurerRig = {
  "name": "冒险家",
  "atlas": "atlas.png",
  "cycle": 1.1,
  "stance": 0.61,
  "sprites": {
    "side_idle": {"rect": [3, 3, 326, 640], "offset": [0, 0]},
    "front_idle": {"rect": [332, 3, 327, 635], "offset": [0, 0]},
    "front_body": {"rect": [662, 3, 327, 555], "offset": [0, 0]},
    "side_body": {"rect": [3, 646, 326, 548], "offset": [0, 0]},
    "side_apron": {"rect": [332, 646, 69, 146], "offset": [59, 408]},
    "front_right_glove": {"rect": [404, 646, 71, 116], "offset": [239, 348]},
    "front_left_glove": {"rect": [478, 646, 78, 114], "offset": [12, 350]},
    "side_far_thigh": {"rect": [559, 646, 89, 104], "offset": [89, 457]},
    "side_near_thigh": {"rect": [651, 646, 99, 103], "offset": [132, 461]},
    "front_left_sleeve": {"rect": [753, 646, 79, 102], "offset": [30, 280]},
    "front_right_sleeve": {"rect": [835, 646, 77, 102], "offset": [217, 280]},
    "front_left_thigh": {"rect": [915, 646, 72, 93], "offset": [79, 479]},
    "front_right_thigh": {"rect": [3, 1197, 72, 93], "offset": [175, 479]},
    "side_far_sleeve": {"rect": [78, 1197, 85, 87], "offset": [121, 291]},
    "side_near_sleeve": {"rect": [166, 1197, 85, 87], "offset": [161, 288]},
    "side_far_glove": {"rect": [254, 1197, 100, 74], "offset": [92, 348]},
    "side_near_glove": {"rect": [357, 1197, 100, 74], "offset": [132, 345]},
    "side_near_shin": {"rect": [460, 1197, 64, 70], "offset": [164, 525]},
    "side_far_shin": {"rect": [527, 1197, 64, 66], "offset": [93, 529]},
    "side_near_boot": {"rect": [594, 1197, 85, 66], "offset": [146, 574]},
    "front_left_boot": {"rect": [682, 1197, 76, 62], "offset": [67, 573]},
    "front_right_boot": {"rect": [761, 1197, 74, 62], "offset": [184, 573]},
    "side_far_boot": {"rect": [838, 1197, 87, 58], "offset": [66, 574]},
    "front_left_shin": {"rect": [928, 1197, 72, 56], "offset": [77, 539]},
    "front_right_shin": {"rect": [3, 1293, 70, 56], "offset": [177, 539]}
  },
  "views": {
    "front": {
      "origin": [
        163,
        634
      ],
      "height": 635,
      "idle": "front_idle",
      "motion": {
        "stride": 44,
        "lift": 30,
        "settle": 4,
        "bob": 5,
        "sway": 3.5,
        "lean": 0.8,
        "armSwing": 8,
        "armBend": 4,
        "armLift": 7
      },
      "legs": [
        {
          "joints": [
            [
              112,
              486
            ],
            [
              114,
              552
            ],
            [
              107,
              586
            ]
          ],
          "sole": 634,
          "sprites": [
            "front_left_thigh",
            "front_left_shin",
            "front_left_boot"
          ]
        },
        {
          "joints": [
            [
              214,
              486
            ],
            [
              212,
              552
            ],
            [
              219,
              586
            ]
          ],
          "sole": 634,
          "sprites": [
            "front_right_thigh",
            "front_right_shin",
            "front_right_boot"
          ]
        }
      ],
      "arms": [
        {
          "joints": [
            [
              92,
              308
            ],
            [
              58,
              366
            ],
            [
              46,
              411
            ]
          ],
          "behind": true,
          "sprites": [
            "front_left_sleeve",
            "front_left_glove"
          ]
        },
        {
          "joints": [
            [
              234,
              308
            ],
            [
              268,
              366
            ],
            [
              280,
              411
            ]
          ],
          "behind": true,
          "sprites": [
            "front_right_sleeve",
            "front_right_glove"
          ]
        }
      ],
      "body": "front_body",
      "sequence": {
        "atlas": "front-walk.png",
        "height": 451,
        "frames": [
          {
            "rect": [
              1,
              1,
              234,
              445
            ],
            "offset": [
              -116,
              -428
            ],
            "contacts": [
              [
                -23.0,
                13.0
              ],
              [
                22.0,
                -14.0
              ]
            ]
          },
          {
            "rect": [
              273,
              1,
              231,
              440
            ],
            "offset": [
              -115,
              -426
            ],
            "contacts": [
              [
                -23.0,
                11.31
              ],
              [
                22.0,
                -15.69
              ]
            ]
          },
          {
            "rect": [
              545,
              1,
              231,
              441
            ],
            "offset": [
              -115,
              -426
            ],
            "contacts": [
              [
                -23.0,
                9.62
              ]
            ]
          },
          {
            "rect": [
              817,
              1,
              229,
              443
            ],
            "offset": [
              -114,
              -425
            ],
            "contacts": [
              [
                -23.0,
                7.94
              ]
            ]
          },
          {
            "rect": [
              1089,
              1,
              229,
              445
            ],
            "offset": [
              -114,
              -426
            ],
            "contacts": [
              [
                -23.0,
                6.25
              ]
            ]
          },
          {
            "rect": [
              1361,
              1,
              229,
              434
            ],
            "offset": [
              -114,
              -426
            ],
            "contacts": [
              [
                -23.0,
                4.56
              ]
            ]
          },
          {
            "rect": [
              1,
              478,
              229,
              434
            ],
            "offset": [
              -114,
              -427
            ],
            "contacts": [
              [
                -23.0,
                2.88
              ]
            ]
          },
          {
            "rect": [
              273,
              478,
              231,
              434
            ],
            "offset": [
              -116,
              -429
            ],
            "contacts": [
              [
                -23.0,
                1.19
              ]
            ]
          },
          {
            "rect": [
              545,
              478,
              232,
              434
            ],
            "offset": [
              -116,
              -431
            ],
            "contacts": [
              [
                -23.0,
                -0.5
              ]
            ]
          },
          {
            "rect": [
              817,
              478,
              229,
              438
            ],
            "offset": [
              -114,
              -431
            ],
            "contacts": [
              [
                -23.0,
                -2.19
              ]
            ]
          },
          {
            "rect": [
              1089,
              478,
              229,
              454
            ],
            "offset": [
              -114,
              -431
            ],
            "contacts": [
              [
                -23.0,
                -3.88
              ]
            ]
          },
          {
            "rect": [
              1361,
              478,
              229,
              458
            ],
            "offset": [
              -114,
              -432
            ],
            "contacts": [
              [
                -23.0,
                -5.56
              ]
            ]
          },
          {
            "rect": [
              1,
              955,
              229,
              459
            ],
            "offset": [
              -114,
              -431
            ],
            "contacts": [
              [
                -23.0,
                -7.25
              ]
            ]
          },
          {
            "rect": [
              273,
              955,
              232,
              462
            ],
            "offset": [
              -115,
              -431
            ],
            "contacts": [
              [
                -23.0,
                -8.94
              ]
            ]
          },
          {
            "rect": [
              545,
              955,
              232,
              461
            ],
            "offset": [
              -115,
              -430
            ],
            "contacts": [
              [
                -23.0,
                -10.62
              ]
            ]
          },
          {
            "rect": [
              817,
              955,
              231,
              453
            ],
            "offset": [
              -115,
              -428
            ],
            "contacts": [
              [
                -23.0,
                -12.31
              ]
            ]
          },
          {
            "rect": [
              1089,
              955,
              237,
              449
            ],
            "offset": [
              -118,
              -429
            ],
            "contacts": [
              [
                -23.0,
                -14.0
              ],
              [
                22.0,
                13.0
              ]
            ]
          },
          {
            "rect": [
              1361,
              955,
              233,
              445
            ],
            "offset": [
              -116,
              -427
            ],
            "contacts": [
              [
                -23.0,
                -15.69
              ],
              [
                22.0,
                11.31
              ]
            ]
          },
          {
            "rect": [
              1,
              1432,
              233,
              442
            ],
            "offset": [
              -116,
              -426
            ],
            "contacts": [
              [
                22.0,
                9.62
              ]
            ]
          },
          {
            "rect": [
              273,
              1432,
              232,
              444
            ],
            "offset": [
              -116,
              -425
            ],
            "contacts": [
              [
                22.0,
                7.94
              ]
            ]
          },
          {
            "rect": [
              545,
              1432,
              232,
              446
            ],
            "offset": [
              -116,
              -426
            ],
            "contacts": [
              [
                22.0,
                6.25
              ]
            ]
          },
          {
            "rect": [
              817,
              1432,
              231,
              435
            ],
            "offset": [
              -116,
              -426
            ],
            "contacts": [
              [
                22.0,
                4.56
              ]
            ]
          },
          {
            "rect": [
              1089,
              1432,
              232,
              440
            ],
            "offset": [
              -116,
              -427
            ],
            "contacts": [
              [
                22.0,
                2.88
              ]
            ]
          },
          {
            "rect": [
              1361,
              1432,
              234,
              446
            ],
            "offset": [
              -117,
              -430
            ],
            "contacts": [
              [
                22.0,
                1.19
              ]
            ]
          },
          {
            "rect": [
              1,
              1909,
              234,
              449
            ],
            "offset": [
              -117,
              -432
            ],
            "contacts": [
              [
                22.0,
                -0.5
              ]
            ]
          },
          {
            "rect": [
              273,
              1909,
              231,
              447
            ],
            "offset": [
              -115,
              -431
            ],
            "contacts": [
              [
                22.0,
                -2.19
              ]
            ]
          },
          {
            "rect": [
              545,
              1909,
              230,
              445
            ],
            "offset": [
              -115,
              -431
            ],
            "contacts": [
              [
                22.0,
                -3.88
              ]
            ]
          },
          {
            "rect": [
              817,
              1909,
              230,
              447
            ],
            "offset": [
              -115,
              -432
            ],
            "contacts": [
              [
                22.0,
                -5.56
              ]
            ]
          },
          {
            "rect": [
              1089,
              1909,
              231,
              446
            ],
            "offset": [
              -115,
              -431
            ],
            "contacts": [
              [
                22.0,
                -7.25
              ]
            ]
          },
          {
            "rect": [
              1361,
              1909,
              232,
              447
            ],
            "offset": [
              -116,
              -431
            ],
            "contacts": [
              [
                22.0,
                -8.94
              ]
            ]
          },
          {
            "rect": [
              1,
              2386,
              231,
              446
            ],
            "offset": [
              -115,
              -430
            ],
            "contacts": [
              [
                22.0,
                -10.62
              ]
            ]
          },
          {
            "rect": [
              273,
              2386,
              231,
              444
            ],
            "offset": [
              -115,
              -428
            ],
            "contacts": [
              [
                22.0,
                -12.31
              ]
            ]
          }
        ],
        "cycleDistance": 76.0310421286031
      }
    },
    "side": {
      "origin": [
        163,
        639
      ],
      "height": 640,
      "idle": "side_idle",
      "motion": {
        "stride": 148,
        "lift": 52,
        "settle": 25,
        "bob": 8,
        "sway": 0,
        "lean": 1.45,
        "armSwing": 29,
        "armBend": 34,
        "roll": true,
        "relaxedArms": true
      },
      "legs": [
        {
          "joints": [
            [
              143,
              456
            ],
            [
              129,
              534
            ],
            [
              127,
              586
            ]
          ],
          "stepCenter": 161,
          "sole": 630,
          "bend": -1,
          "toe": [
            75,
            630
          ],
          "heel": [
            139,
            630
          ],
          "sprites": [
            "side_far_thigh",
            "side_far_shin",
            "side_far_boot"
          ]
        },
        {
          "joints": [
            [
              180,
              463
            ],
            [
              203,
              541
            ],
            [
              195,
              585
            ]
          ],
          "stepCenter": 164,
          "sole": 638,
          "bend": -1,
          "toe": [
            158,
            638
          ],
          "heel": [
            211,
            638
          ],
          "sprites": [
            "side_near_thigh",
            "side_near_shin",
            "side_near_boot"
          ]
        }
      ],
      "arms": [
        {
          "joints": [
            [
              141,
              314
            ],
            [
              167,
              362
            ],
            [
              114,
              402
            ]
          ],
          "behind": true,
          "sprites": [
            "side_far_sleeve",
            "side_far_glove"
          ]
        },
        {
          "joints": [
            [
              181,
              311
            ],
            [
              207,
              359
            ],
            [
              154,
              399
            ]
          ],
          "behind": false,
          "sprites": [
            "side_near_sleeve",
            "side_near_glove"
          ]
        }
      ],
      "cloth": {
        "sprite": "side_apron",
        "pivot": [
          98,
          438
        ],
        "swing": 6
      },
      "body": "side_body"
    }
  }
};
