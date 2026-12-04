"
I turn the placement of another layout, `layout`, by `angle` degrees counter-clockwise, so that any layout can fill in any direction: a flow turned by 180 degrees fills its rows from right to left, by 90 degrees its columns from bottom to top, by 30 degrees its rows rise to the right. Nodes are not turned: they keep their extent and stay upright. I am Laymina's answer to the `angle:` of every Telescope layout. See `LmLayout` for what all layouts share.

```
   layout (a flow)      angle 180            angle 90
   [1] [2] [3]          [3] [2] [1]          [3]
   [4] [5]                  [5] [4]          [2] [5]
                                             [1] [4]
   nodes keep their extent and stay upright
```

## Examples

```
LmRotatedLayout exampleTiltedFlow.
LmBlocGraphBuilder exampleRotatedFlow
```

## Design Rationale

- **A combinator, not a parameter of every layout.** Like `LmConditionalLayout`, I wrap a layout instead of adding an angle to each one: every layout, present or future, can be turned, and no layout carries code for it. The tree and Sugiyama layouts keep their own `orientation`, which also keeps the order of siblings readable.
- **My layout sees turned nodes.** It places each node as large as the box enclosing it once turned by my angle (`turnedLevelOf:`), as Telescope does. Boxes it keeps apart therefore keep the upright nodes apart, at the price of extra room for angles that are not right angles.
- **A turn, not a mirror.** Turning by 180 degrees also stacks rows upward. Filling rows from right to left while still stacking them downward is a mirror, which I do not offer.
- **Right angles are exact** (`cosine`, `sine`): a quarter or half turn moves integer positions to integer positions.

## Usage

1. Users create me (`LmRotatedLayout new`), set `layout:` and `angle:`, and give me to a container with `LmNodeContainer>>layout:`; the layout studio lists me as Rotated.
2. My parameters, described by `parameters`:
	- `layout` (a new `LmFlowLayout`): places the nodes before they are turned.
	- `angle` (0): degrees, counter-clockwise on the screen.
3. Each new instance gets its own default layout. I keep no state between two calls of `place:`.

## Implementation Notes

- `place:` gives my layout a level with the turned extents, then moves each node so that its center is the center my layout chose, turned; waypoints are turned the same way. `LmLayoutEngine` then translates the whole placement to the padding, so turning around the origin is enough.
- Costs: those of my layout, plus one linear pass.

## Invariants and Assumptions

- My layout places nodes of given extents: a layout that sizes its nodes (`sizesNodes`, such as `LmTreeMapLayout`) cannot be turned; the layout studio does not offer it.
- Nodes keep their own extent: when my layout stretches a node (`LmFlowLayout` with `#stretch`), the node is centered where its stretched box went, as with `#center`.
- The edges my layout sees are those of my level: an edge filter set on my layout is not applied (`usesEdgesSatisfying:` belongs on me).
"
Class {
	#name : 'LmRotatedLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'layout',
		'angle'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmRotatedLayout class >> description [

	^ 'Turns the placement of another layout by an angle, counter-clockwise: a flow at 180 degrees fills its rows from right to left, at 90 degrees its columns from bottom to top. Nodes stay upright.'
]

{ #category : 'examples' }
LmRotatedLayout class >> exampleTiltedFlow [
	"Inspect a small class hierarchy laid out by a flow whose rows rise by 30 degrees."

	<example>
	^ self sampleSmall computeLayout inspect
]

{ #category : 'instances' }
LmRotatedLayout class >> instanceRightToLeftFlow [
	"A flow turned by half a turn: rows filled from right to left and stacked upward."

	<sampleInstance>
	^ self new
		  layout: LmFlowLayout new;
		  angle: 180;
		  yourself
]

{ #category : 'instances' }
LmRotatedLayout class >> instanceTiltedFlow [
	"A square flow rising by 30 degrees, its rows going up to the right."

	<sampleInstance>
	^ self new
		  layout: (LmFlowLayout new
			   aspectRatio: 1;
			   yourself);
		  angle: 30;
		  yourself
]

{ #category : 'instances' }
LmRotatedLayout class >> instanceUpwardColumns [
	"A flow turned by a quarter turn: columns filled from bottom to top and stacked rightward."

	<sampleInstance>
	^ self new
		  layout: LmFlowLayout new;
		  angle: 90;
		  yourself
]

{ #category : 'describing' }
LmRotatedLayout class >> layoutName [

	^ 'Rotated'
]

{ #category : 'describing' }
LmRotatedLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder layout: #layout)
		label: 'Layout';
		default: LmFlowLayout new;
		help: 'Places the nodes before they are turned.'.
	(aBuilder number: #angle)
		label: 'Angle';
		default: 0;
		minimum: 0;
		maximum: 360;
		help:
			'Degrees, counter-clockwise, by which the placement of the layout is turned: 90 turns rows filled from left to right into columns filled from bottom to top, 180 fills them from right to left.'
]

{ #category : 'private - demo' }
LmRotatedLayout class >> sampleLayout [

	^ self instanceTiltedFlow
]

{ #category : 'samples' }
LmRotatedLayout class >> sampleTiltedFlow [

	<layoutSample>
	^ self newSample
		  name: 'Tilted boxes';
		  description: 'Twelve boxes in a flow, turned by 30 degrees.';
		  nodes: (1 to: 12) asArray;
		  extents: ((1 to: 12) collect: [ :each |
			   {
				   each.
				   (each * 37 \\ 60 + 20).
				   (each * 23 \\ 40 + 15) } ]);
		  parameters: { (#angle -> 30) };
		  yourself
]

{ #category : 'samples' }
LmRotatedLayout class >> sampleTiltedTree [

	<layoutSample>
	^ self newSample
		  name: 'Tilted tree';
		  description: 'The small tree laid out by a tree layout, turned by -20 degrees.';
		  edges: self smallHierarchyEdges;
		  parameters: {
			  (#layout -> LmTreeLayout new).
			  (#angle -> -20) };
		  yourself
]

{ #category : 'accessing' }
LmRotatedLayout >> angle [
	"Answer the angle, in degrees counter-clockwise, by which I turn the placement of my layout."

	^ angle
]

{ #category : 'accessing' }
LmRotatedLayout >> angle: aNumber [

	angle := aNumber
]

{ #category : 'private' }
LmRotatedLayout >> cosine [
	"Answer the cosine of my angle, exact for right angles so that turned placements keep integer positions."

	^ (angle \\ 90) isZero
		  ifTrue: [ #( 1 0 -1 0 ) at: angle // 90 \\ 4 + 1 ]
		  ifFalse: [ angle degreesToRadians cos ]
]

{ #category : 'initialization' }
LmRotatedLayout >> initialize [

	super initialize.
	layout := LmFlowLayout new.
	angle := 0
]

{ #category : 'accessing' }
LmRotatedLayout >> layout [
	"Answer the layout whose placement I turn."

	^ layout
]

{ #category : 'accessing' }
LmRotatedLayout >> layout: aLayout [

	layout := aLayout
]

{ #category : 'placing' }
LmRotatedLayout >> place: aLevel [
	"Let my layout place the nodes of aLevel as they look once turned back by my angle, then turn its placement by my angle: node centers and waypoints move, nodes keep their own extent and stay upright."

	| turned placement |
	turned := layout place: (self turnedLevelOf: aLevel).
	placement := LmPlacement on: aLevel.
	aLevel nodes do: [ :each | placement centerAt: each put: (self turn: (turned centerOf: each)) ].
	turned waypointsDo: [ :edge :points | placement waypointsAt: edge put: (points collect: [ :each | self turn: each ]) ].
	^ placement
]

{ #category : 'private' }
LmRotatedLayout >> sine [
	"Answer the sine of my angle, exact for right angles so that turned placements keep integer positions."

	^ (angle \\ 90) isZero
		  ifTrue: [ #( 0 1 0 -1 ) at: angle // 90 \\ 4 + 1 ]
		  ifFalse: [ angle degreesToRadians sin ]
]

{ #category : 'private' }
LmRotatedLayout >> turn: aPoint [
	"Answer aPoint turned around the origin by my angle, counter-clockwise on the screen, whose y axis goes down."

	| cosine sine |
	cosine := self cosine.
	sine := self sine.
	^ (aPoint x * cosine) + (aPoint y * sine) @ ((aPoint y * cosine) - (aPoint x * sine))
]

{ #category : 'private' }
LmRotatedLayout >> turnedLevelOf: aLevel [
	"Answer aLevel with each node as large as the box enclosing it once turned by my angle, so that boxes my layout keeps apart keep the upright nodes apart."

	| cosine sine extents |
	cosine := self cosine abs.
	sine := self sine abs.
	extents := IdentityDictionary new.
	aLevel nodes do: [ :each |
		| extent |
		extent := aLevel extentOf: each.
		extents at: each put: (extent x * cosine) + (extent y * sine) @ ((extent x * sine) + (extent y * cosine)) ].
	^ LmLevel nodes: aLevel nodes extents: extents edges: aLevel edges
]
