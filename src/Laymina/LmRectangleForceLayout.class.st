"
I am a force layout whose nodes stay inside a rectangle of extent `enclosingExtent` (Roassal's rectangle force layout): its sides push away the nodes coming closer than `wallDistance`, and after each step every node box is moved back inside. See `LmForceLayout` for the simulation.

```
   +--enclosingExtent-------+
   |  a ----- b             |    a force layout whose walls push
   |   \       \            |    away nodes closer than wallDistance;
   |    c       d       e  -|->  after each step a node outside
   +------------------------+    is moved back inside
```

## Examples

```
LmBlocGraphBuilder exampleRectangleForce
```

## Design Rationale

- **Soft walls and a hard limit.** The wall force (`addBoundaryForcesTo:at:in:`) keeps nodes from gathering along the sides; the clamp (`constrainCenters:in:`) guarantees what the force cannot: no box leaves the rectangle. Roassal only has the force.
- **One simulation for the whole level.** `LmForceLayout` simulates each connected component alone and packs them side by side, which would give each its own rectangle; I simulate the level at once, so all components share the rectangle and the repulsion keeps them apart.
- **The simulation hooks are on the layout.** `LmForceLayoutStepper` asks its layout for boundary forces and constraints at each step, and `LmForceLayout` answers none: the stepper stays the same for both layouts.
- **Limit.** A rectangle too small for the graph is crowded: the repulsion presses the nodes outward and they gather in bands just inside the walls. Lower the `charge`, raise the `gravity` or enlarge the rectangle.

## Usage

1. Users create me (`LmRectangleForceLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, after those of `LmForceLayout`:
	- `enclosingExtent` (500 @ 500): width and height of the rectangle, whose top left corner is the origin of the placement.
	- `wallDistance` (50): distance from a side under which it pushes a node.
	- `wallStrength` (2): strength of that push; 0 keeps only the clamp.

## Implementation Notes

- A side at distance d < `wallDistance` from a node box pushes it away with (`wallDistance` - d) × `wallStrength` (`wallPushAt:`); the push is a force, so it is scaled by the temperature as the others.
- The clamp moves a center between half the node extent and the rectangle extent minus it; a node larger than the rectangle starts at its top or left side. It is applied to the start positions too.

## Invariants and Assumptions

- Every node no larger than the rectangle ends inside it.
"
Class {
	#name : 'LmRectangleForceLayout',
	#superclass : 'LmForceLayout',
	#instVars : [
		'enclosingExtent',
		'wallDistance',
		'wallStrength'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmRectangleForceLayout class >> description [

	^ 'A force layout whose nodes stay inside a rectangle of a given extent: walls push away the nodes coming close to its sides, and no node box leaves it. All the components share the rectangle.'
]

{ #category : 'instances' }
LmRectangleForceLayout class >> instanceWide [
	"A force layout keeping its nodes in a band twice as wide as tall, 800 by 400, with short springs."

	<sampleInstance>
	^ self new
		  enclosingExtent: 800 @ 400;
		  springLength: 15;
		  charge: 60;
		  yourself
]

{ #category : 'describing' }
LmRectangleForceLayout class >> layoutName [

	^ 'Force in a rectangle'
]

{ #category : 'describing' }
LmRectangleForceLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder point: #enclosingExtent)
		label: 'Rectangle extent';
		default: 500 @ 500;
		help: 'Width and height of the rectangle the nodes stay in.'.
	(aBuilder number: #wallDistance)
		label: 'Wall distance';
		default: 50;
		minimum: 0;
		help: 'Distance from a side of the rectangle under which the side pushes a node away.'.
	(aBuilder number: #wallStrength)
		label: 'Wall strength';
		default: 2;
		minimum: 0;
		help:
			'How strongly the sides push the nodes close to them; 0 only keeps the nodes inside, and nodes then gather along the sides of a crowded rectangle.'
]

{ #category : 'simulating' }
LmRectangleForceLayout >> addBoundaryForcesTo: aDictionary at: aDictionaryOfCenters in: aLevel [
	"Push each node closer than wallDistance to a side of the rectangle away from it, the more the closer, as Roassal does."

	aDictionaryOfCenters keysAndValuesDo: [ :node :center |
		| half push |
		half := (aLevel extentOf: node) / 2.
		push := (self wallPushAt: center x - half x) - (self wallPushAt: enclosingExtent x - center x - half x)
		        @ ((self wallPushAt: center y - half y) - (self wallPushAt: enclosingExtent y - center y - half y)).
		aDictionary at: node put: (aDictionary at: node) + push ]
]

{ #category : 'simulating' }
LmRectangleForceLayout >> constrainCenters: aDictionaryOfCenters in: aLevel [
	"Move each center so that the box of its node is inside the rectangle; a node larger than the rectangle starts at its top or left side."

	aDictionaryOfCenters keysAndValuesDo: [ :node :center |
		| half |
		half := (aLevel extentOf: node) / 2.
		aDictionaryOfCenters
			at: node
			put: (center x min: enclosingExtent x - half x max: half x) @ (center y min: enclosingExtent y - half y max: half y) ]
]

{ #category : 'accessing' }
LmRectangleForceLayout >> enclosingExtent [

	^ enclosingExtent
]

{ #category : 'accessing' }
LmRectangleForceLayout >> enclosingExtent: aPoint [

	enclosingExtent := aPoint
]

{ #category : 'initialization' }
LmRectangleForceLayout >> initialize [

	super initialize.
	enclosingExtent := 500 @ 500.
	wallDistance := 50.
	wallStrength := 2
]

{ #category : 'placing' }
LmRectangleForceLayout >> place: aLevel [
	"Simulate the whole level at once, components included, so that they all share the rectangle."

	^ (self stepperOn: aLevel)
		  run;
		  placement
]

{ #category : 'accessing' }
LmRectangleForceLayout >> wallDistance [

	^ wallDistance
]

{ #category : 'accessing' }
LmRectangleForceLayout >> wallDistance: aNumber [

	wallDistance := aNumber
]

{ #category : 'private' }
LmRectangleForceLayout >> wallPushAt: aDistance [
	"Answer the push of a wall on a node aDistance away from it."

	aDistance >= wallDistance ifTrue: [ ^ 0 ].
	^ wallDistance - aDistance * wallStrength
]

{ #category : 'accessing' }
LmRectangleForceLayout >> wallStrength [

	^ wallStrength
]

{ #category : 'accessing' }
LmRectangleForceLayout >> wallStrength: aNumber [

	wallStrength := aNumber
]
