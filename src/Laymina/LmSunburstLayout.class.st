"
I lay out the nodes of a container and all the nodes below them as a sunburst: the partition of `LmPartitionLayout` bent into rings. Each depth of the nesting is a ring around a common center, and each node a sector of its ring whose angle is proportional to its weight, within the angle of its parent. A single top node can be the center disk. Edges are ignored for placement, and hidden unless `showEdges` is set. See `LmLayout` for what all layouts share.

```
          .-~~~~~~-.          ring 2: grandchildren
       .'  .-~~~~-.  '.       ring 1: children, each a
      /  .' center '.  \      sector as wide as its weight
      |  |  (root)  |  |
      \  '.        .'  /
       '.  '-....-'  .'
          '-......-'
```

## Examples

```
LmSunburstLayout exampleNestedPackages.
LmBlocGraphBuilder exampleSunburst
```

## Design Rationale

- **The same partition as the icicle.** `LmPartitionRun` gives each node its span (a fraction of the turn) and its depth; I map the span to angles from `startAngle` and the depth to a ring.
- **Nodes are ring sectors, kept as boxes too.** For each node I give the result its `LmArc` (`LmLayoutResult>>setArc:of:`) and, as bounds, the smallest box around it, relative to its parent as all bounds are. The spatial index and the metrics keep working on boxes; point searches of the result check the arc.
- **Two ways to size the rings, as Roassal's sunburst layouts**: by default (`ringWidth` 0) the rings fill a disk as large as my `extent` allows, with radii growing as the square root of the depth so that all rings have the same area (Roassal's `RSSunburstExtentLayout`); with a `ringWidth`, each ring has that width around a center of `centerWidth` (`RSSunburstConstantWidthLayout`), and my extent follows the depth (`laidOutExtent`).
- **The center.** With `hasCenter` and a single top node, that node is the center disk; otherwise the top nodes make the first ring around an empty center, as Roassal does for several roots.
- **Angles follow Bloc**: degrees, 0 pointing right, clockwise on screen.

## Usage

1. Users create me (`LmSunburstLayout new`), set my parameters and weight block, and give me to a container with `LmNodeContainer>>layout:`, usually the graph.
2. My parameters, described by `parameters`: `extent` (500 @ 500), `ringWidth` (0: fit the extent), `centerWidth` (50, with a ring width), `hasCenter` (true), `ringGap` (5, between rings), `startAngle` (0), `showEdges` (false). `weight:` is not a parameter: a block cannot be edited in a form.
3. `LmLayoutEngine>>layOut:` sends me `boundsOfDescendantsOf:from:into:` then `laidOutExtent`.
4. `LmBlocGraphBuilder>>place:` shapes the element of each node as its arc (`BlAnnulusSectorGeometry`).

## Invariants and Assumptions

- Nodes have no extent of their own here, and their padding is ignored.
- Every node below my container gets an arc in the result.
"
Class {
	#name : 'LmSunburstLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'extent',
		'ringWidth',
		'centerWidth',
		'hasCenter',
		'ringGap',
		'startAngle',
		'weight',
		'showEdges',
		'laidOutExtent',
		'clockwise'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmSunburstLayout class >> description [

	^ 'One ring per depth of the nesting around a center; each node is a sector of its ring with an angle proportional to its weight, within the angle of its parent (sunburst). Edges are ignored.'
]

{ #category : 'examples' }
LmSunburstLayout class >> exampleNestedPackages [
	"Inspect packages holding classes laid out as a sunburst: packages on the first ring, their classes on the second."

	<example>
	| graph |
	graph := LmGraph instanceNestedPackages.
	graph layout: self instanceSmall.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmSunburstLayout class >> instanceSmall [
	"A sunburst in a disk of 300 @ 300, each leaf weighing 1."

	<sampleInstance>
	^ self new
		  extent: 300 @ 300;
		  yourself
]

{ #category : 'describing' }
LmSunburstLayout class >> layoutName [

	^ 'Sunburst'
]

{ #category : 'describing' }
LmSunburstLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder point: #extent)
		label: 'Extent';
		default: 500 @ 500;
		help: 'The rings fill a disk as large as this extent allows, when they have no ring width.'.
	(aBuilder number: #ringWidth)
		label: 'Ring width';
		default: 0;
		help: 'Width of each ring; 0 makes the rings fill the extent, all of the same area.'.
	(aBuilder number: #centerWidth)
		label: 'Center width';
		default: 50;
		help: 'Radius of the center, when the rings have a width.'.
	(aBuilder boolean: #hasCenter)
		label: 'Center node';
		default: true;
		help: 'Draw a single top node as the center disk; otherwise the top nodes make the first ring.'.
	(aBuilder number: #ringGap)
		label: 'Ring gap';
		default: 5;
		help: 'Space between two rings.'.
	(aBuilder number: #startAngle)
		label: 'Start angle';
		default: 0;
		help: 'Where each ring starts, in degrees: 0 points right.'.
	(aBuilder boolean: #clockwise)
		label: 'Clockwise';
		default: true;
		help: 'The nodes of a ring follow each other clockwise; counterclockwise as in Roassal otherwise.'.
	(aBuilder boolean: #showEdges)
		label: 'Show edges';
		default: false;
		help: 'Draw the edges between the nodes, from the middle of their sectors.'
]

{ #category : 'samples' }
LmSunburstLayout class >> sampleCollections [

	<layoutSample>
	^ self newSample
		  name: 'Collections, sunburst';
		  description: 'Part of the Collection hierarchy, Collection in the center, each class weighted by its number of methods.';
		  nodes: #( #Collection );
		  boxes: LmPartitionLayout collectionBoxes;
		  parameters: {
			  (#extent -> (500 @ 500)).
			  (#weight -> [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ]) };
		  yourself
]

{ #category : 'samples' }
LmSunburstLayout class >> sampleCollectionsConstantWidth [

	<layoutSample>
	^ self sampleCollections
		  name: 'Collections, sunburst of constant rings';
		  description: 'The same hierarchy with rings 40 wide around a center of 50.';
		  parameters: {
			  (#ringWidth -> 40).
			  (#weight -> [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ]) };
		  yourself
]

{ #category : 'describing' }
LmSunburstLayout class >> usesEdges [

	^ false
]

{ #category : 'private' }
LmSunburstLayout >> arcOfSpan: aSpan center: aPoint radii: anArray [
	"Answer the arc of a node of span aSpan ({ start. end. depth }, fractions of the turn): from my start angle, clockwise or not."

	| from to |
	from := (aSpan first * 360) asFloat.
	to := (aSpan second * 360) asFloat.
	self clockwise ifFalse: [
		| turned |
		turned := 0 - to.
		to := 0 - from.
		from := turned ].
	^ LmArc
		  center: aPoint
		  innerRadius: anArray first
		  outerRadius: anArray second
		  startAngle: startAngle + from
		  endAngle: startAngle + to
]

{ #category : 'private' }
LmSunburstLayout >> boundary: anInteger of: aSlotCount [
	"Answer the radius where ring slot anInteger starts (slot 0 is the center), aSlotCount slots in all: the rings fill my extent with equal areas, or have my ring width around my center width."

	ringWidth > 0 ifFalse: [ ^ (extent x min: extent y) / 2 * (anInteger / aSlotCount) sqrt ].
	anInteger = 0 ifTrue: [ ^ 0 ].
	^ centerWidth + (anInteger - 1 * (ringWidth + ringGap))
]

{ #category : 'placing' }
LmSunburstLayout >> boundsOfDescendantsOf: aContainer from: aPreviousResult into: aResult [
	"Answer the bounds of every node below aContainer, each relative to its parent, as the box around its arc: one ring per depth, each node a sector proportional to its weight, within the angle of its parent (LmPartitionRun). Give aResult the arc of each node."

	| run spans slots firstSlot radius center arcs bounds |
	run := LmPartitionRun on: aContainer weight: weight.
	spans := run spans.
	bounds := IdentityDictionary new.
	spans ifEmpty: [
		laidOutExtent := 0 @ 0.
		^ bounds ].
	firstSlot := (hasCenter and: [ aContainer children size = 1 ])
		             ifTrue: [ 0 ]
		             ifFalse: [ 1 ].
	slots := run depth + firstSlot.
	radius := (self boundary: slots of: slots) asFloat.
	laidOutExtent := (2 * radius) asPoint.
	center := aContainer padding asPoint + radius.
	arcs := IdentityDictionary new.
	spans keysAndValuesDo: [ :node :span |
		arcs at: node put: (self arcOfSpan: span center: center radii: (self radiiOf: span third + firstSlot of: slots)) ].
	arcs keysAndValuesDo: [ :node :arc |
		| parentOrigin |
		aResult ifNotNil: [ aResult setArc: arc of: node ].
		parentOrigin := (arcs at: node parent ifAbsent: [ nil ]) ifNil: [ 0 @ 0 ] ifNotNil: [ :parentArc | parentArc bounds origin ].
		bounds at: node put: (arc bounds translateBy: parentOrigin negated) ].
	^ bounds
]

{ #category : 'accessing' }
LmSunburstLayout >> centerWidth [

	^ centerWidth
]

{ #category : 'accessing' }
LmSunburstLayout >> centerWidth: aNumber [
	"The radius of the center (disk or hole) when rings have a fixed width."

	centerWidth := aNumber
]

{ #category : 'accessing' }
LmSunburstLayout >> clockwise [

	^ clockwise ifNil: [ true ]
]

{ #category : 'accessing' }
LmSunburstLayout >> clockwise: aBoolean [
	"Whether the nodes of a ring follow each other clockwise on screen (true, the default) or counterclockwise, as in Roassal."

	clockwise := aBoolean
]

{ #category : 'accessing' }
LmSunburstLayout >> extent [
	"Answer the extent my rings fill when they have no fixed width."

	^ extent
]

{ #category : 'accessing' }
LmSunburstLayout >> extent: aPoint [

	extent := aPoint
]

{ #category : 'accessing' }
LmSunburstLayout >> hasCenter [

	^ hasCenter
]

{ #category : 'accessing' }
LmSunburstLayout >> hasCenter: aBoolean [
	"Whether a single top node is drawn as the center disk; otherwise the top nodes make the first ring around an empty center."

	hasCenter := aBoolean
]

{ #category : 'initialization' }
LmSunburstLayout >> initialize [

	super initialize.
	extent := 500 @ 500.
	ringWidth := 0.
	centerWidth := 50.
	hasCenter := true.
	ringGap := 5.
	startAngle := 0.
	showEdges := false.
	weight := [ :model | 1 ]
]

{ #category : 'placing' }
LmSunburstLayout >> laidOutExtent [
	"Answer the extent of the disk I drew: my extent before a run."

	^ laidOutExtent ifNil: [ extent ]
]

{ #category : 'placing' }
LmSunburstLayout >> place: aLevel [
	"I decide the extents of the nodes, which a placement cannot do: LmLayoutEngine sends me boundsOfDescendantsOf:from:into: instead."

	^ self error: 'A sunburst sizes its nodes: give it to a container (LmNodeContainer>>layout:), not to another layout.'
]

{ #category : 'private' }
LmSunburstLayout >> radiiOf: aSlot of: aSlotCount [
	"Answer the inner and outer radius of ring slot aSlot; a ring other than the center leaves my ring gap inside it."

	| inner outer |
	outer := self boundary: aSlot + 1 of: aSlotCount.
	inner := aSlot = 0
		         ifTrue: [ 0 ]
		         ifFalse: [ (self boundary: aSlot of: aSlotCount) + ringGap min: outer ].
	^ {
		  inner asFloat.
		  outer asFloat }
]

{ #category : 'accessing' }
LmSunburstLayout >> ringGap [

	^ ringGap
]

{ #category : 'accessing' }
LmSunburstLayout >> ringGap: aNumber [
	"The space between two rings."

	ringGap := aNumber
]

{ #category : 'accessing' }
LmSunburstLayout >> ringWidth [

	^ ringWidth
]

{ #category : 'accessing' }
LmSunburstLayout >> ringWidth: aNumber [
	"The width of each ring; 0 makes the rings fill my extent, all of the same area."

	ringWidth := aNumber
]

{ #category : 'accessing' }
LmSunburstLayout >> showEdges [

	^ showEdges
]

{ #category : 'accessing' }
LmSunburstLayout >> showEdges: aBoolean [

	showEdges := aBoolean
]

{ #category : 'testing' }
LmSunburstLayout >> showsEdges [

	^ showEdges
]

{ #category : 'testing' }
LmSunburstLayout >> sizesNodes [

	^ true
]

{ #category : 'accessing' }
LmSunburstLayout >> startAngle [

	^ startAngle
]

{ #category : 'accessing' }
LmSunburstLayout >> startAngle: aNumber [
	"Where the first node of each ring starts, in degrees: 0 points right, angles grow clockwise."

	startAngle := aNumber
]

{ #category : 'accessing' }
LmSunburstLayout >> weight [

	^ weight
]

{ #category : 'accessing' }
LmSunburstLayout >> weight: aBlock [
	"aBlock answers the weight of the model of a leaf; a node with children weighs the sum of their weights. Each leaf weighs 1 by default."

	weight := aBlock
]
