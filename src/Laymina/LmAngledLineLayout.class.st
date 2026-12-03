"
I put the nodes of a level one after the other along a line at any angle, in level order: 0 goes right, 90 down, 45 down and to the right. `LmHorizontalLineLayout` and `LmVerticalLineLayout` are the two usual angles, with an alignment across the line that I do not have.

```
   angle 0:  [a] [b] [c] [d]       angle 45:  [a]
                                              [b]
   angle 90:  [a]                                 [c]
              [b]                                     [d]
              [c]
```

## Examples

```
LmBlocGraphBuilder exampleAngledLine
```

## Design Rationale

- **No overlap at any angle.** Two consecutive centers are as far apart along the line as the reach of both boxes in that direction plus `gap`. The reach of a box of extent w @ h along a unit direction (dx, dy) is (|dx| w + |dy| h) / 2: projected on the line, the two boxes are then `gap` apart, so they cannot overlap.
- Nodes are centered on the line; there is no alignment across it, since across a slanted line it has no clear meaning.

## Usage

1. Users create me (`LmAngledLineLayout new`, `instanceSteep`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `angle` (45): direction of the line in degrees.
	- `gap` (10): space between two consecutive nodes, along the line.
3. Edges do not change the placement. I keep no state between two calls of `place:`.

## Invariants and Assumptions

- All centers are on one line, in level order; projected on it, two consecutive boxes are exactly `gap` apart.
"
Class {
	#name : 'LmAngledLineLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'angle',
		'gap'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmAngledLineLayout class >> description [

	^ 'Puts the nodes one after the other in their order, along a line at any angle; consecutive nodes keep the gap between their boxes whatever their sizes.'
]

{ #category : 'instances' }
LmAngledLineLayout class >> instanceSteep [
	"A line going down steeply to the right, at 70 degrees."

	<sampleInstance>
	^ self new
		  angle: 70;
		  yourself
]

{ #category : 'describing' }
LmAngledLineLayout class >> layoutName [

	^ 'Line at an angle'
]

{ #category : 'describing' }
LmAngledLineLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #angle)
		label: 'Angle';
		default: 45;
		help: 'Direction of the line in degrees: 0 goes right, 90 down, 45 down and to the right.'.
	(aBuilder number: #gap)
		label: 'Gap';
		default: 10;
		minimum: 0;
		help: 'Space between two consecutive nodes, along the line.'
]

{ #category : 'describing' }
LmAngledLineLayout class >> usesEdges [

	^ false
]

{ #category : 'accessing' }
LmAngledLineLayout >> angle [
	"Answer the direction of the line in degrees: 0 goes right, 90 down, 45 down and to the right."

	^ angle
]

{ #category : 'accessing' }
LmAngledLineLayout >> angle: aNumber [

	angle := aNumber
]

{ #category : 'accessing' }
LmAngledLineLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmAngledLineLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'initialization' }
LmAngledLineLayout >> initialize [

	super initialize.
	angle := 45.
	gap := 10
]

{ #category : 'placing' }
LmAngledLineLayout >> place: aLevel [
	"Put the nodes one after the other along the direction of my angle, in level order; two consecutive nodes are as far apart along it as their half extents in that direction plus the gap, so their boxes never overlap."

	| placement direction nodes center |
	placement := LmPlacement on: aLevel.
	nodes := aLevel nodes.
	nodes ifEmpty: [ ^ placement ].
	direction := angle degreesToRadians cos @ angle degreesToRadians sin.
	center := 0 @ 0.
	placement centerAt: nodes first put: center.
	nodes overlappingPairsDo: [ :previous :each |
		center := center + (direction
		           *
		           ((self reachOf: (aLevel extentOf: previous) along: direction)
		            + (self reachOf: (aLevel extentOf: each) along: direction) + gap)).
		placement centerAt: each put: center ].
	^ placement
]

{ #category : 'placing' }
LmAngledLineLayout >> reachOf: anExtent along: aDirection [
	"Answer how far a box of anExtent reaches from its center along the unit vector aDirection."

	^ aDirection x abs * anExtent x + (aDirection y abs * anExtent y) / 2
]
