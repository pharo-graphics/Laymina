"
I run another layout, then move its nodes apart until no two of them overlap, moving them only right or down (a scan-line pass, as ELK's overlap removal). I suit layouts that place centers and ignore extents: force, stress, random, or a circle too small for its nodes.

```
   layout                       then me
   +----+                       +----+
   | a +-+--+                   | a  |  +----+
   +---|  b |       ->          +----+  | b  |
       +-+--+                           +----+
         | c  |                   +----+
         +----+                   | c  |
                                  +----+
   overlapping boxes            pushed right or down, gap apart
```

## Examples

```
LmOverlapRemovalLayout exampleForce.
LmOverlapRemovalLayout exampleCompacted
```

## Design Rationale

- Two passes over the nodes, in the order of their left borders, then of their top borders. The first pass pushes a node to the right of each earlier node it overlaps by less in x than in y; the second pushes it below each earlier node it still overlaps. The second pass leaves no overlap. Nodes only move right or down, and of two nodes I separate, the one before stays before; two nodes that never overlapped may change order, when one of them is pushed past the other.
- Each overlap is solved along the axis where it is smaller, so the drawing grows as little as it can in the direction it was already dense.
- Only overlapping nodes move; a placement without overlap comes out unchanged, unless I compact.
- **Compaction is optional** (`compacts`, off by default, ELK's one-dimensional compaction). After the overlaps are removed, a scan by left borders moves each node left until it is `gap` apart from every earlier node facing it (closer than `gap` across the axis), then a scan by top borders moves it up the same way. Of two nodes facing each other, the one before stays before, so no overlap appears; nodes that do not face each other may slide past one another, so the drawing gets denser and its shape may change. Off by default because force and stress layouts express distances that compaction loses.
- Waypoints of my layout are kept as they are: a bend may end up inside a moved node. Use me with layouts that give no waypoints, or route edges straight.

## Usage

1. Users create me (`LmOverlapRemovalLayout new`), give me a layout (`layout:`, a force layout by default) and a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`: `layout`, the layout I run first; `gap` (10), the space I keep between two nodes I separate or compact; `compacts` (false), whether I also shrink the empty space.
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmOverlapRemovalLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'layout',
		'gap',
		'compacts'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmOverlapRemovalLayout class >> description [

	^ 'Runs another layout, then pushes overlapping nodes apart, right or down, until none overlap.'
]

{ #category : 'examples' }
LmOverlapRemovalLayout class >> exampleCompacted [
	"Inspect the medium sample laid out by a loose force layout, then compacted."

	<example>
	| graph |
	graph := self sampleMedium.
	graph layout: self instanceCompacted.
	^ graph computeLayout inspect
]

{ #category : 'examples' }
LmOverlapRemovalLayout class >> exampleForce [
	"Inspect the medium sample laid out by a crowded force layout, its overlaps removed."

	<example>
	^ self sampleMedium computeLayout inspect
]

{ #category : 'instances' }
LmOverlapRemovalLayout class >> instanceCompacted [
	"A loose force layout followed by overlap removal and compaction."

	<sampleInstance>
	^ self new
		  layout: (LmForceLayout new
			   springLength: 80;
			   yourself);
		  compacts: true;
		  yourself
]

{ #category : 'instances' }
LmOverlapRemovalLayout class >> instanceForce [
	"A force layout with short springs, whose nodes would overlap, followed by overlap removal."

	<sampleInstance>
	^ self new
		  layout: (LmForceLayout new
			   springLength: 5;
			   yourself);
		  yourself
]

{ #category : 'describing' }
LmOverlapRemovalLayout class >> layoutName [

	^ 'Overlap removal'
]

{ #category : 'describing' }
LmOverlapRemovalLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder layout: #layout)
		label: 'Layout';
		default: LmForceLayout new;
		help: 'Places the nodes before their overlaps are removed.'.
	(aBuilder number: #gap)
		label: 'Gap';
		default: 10;
		minimum: 0;
		help: 'Space kept between two nodes that are pushed apart.'.
	(aBuilder boolean: #compacts)
		label: 'Compact';
		default: false;
		help: 'Also shrink the empty space, moving nodes left then up, without changing the order of nodes facing each other.'
]

{ #category : 'samples' }
LmOverlapRemovalLayout class >> sampleCompactedBoxes [

	<layoutSample>
	^ self sampleOverlappingBoxes
		  name: 'Large boxes on a ring, compacted';
		  description: 'The same boxes pushed apart, then moved back toward each other to close the empty room, keeping the gap.';
		  parameters: { (#compacts -> true) };
		  yourself
]

{ #category : 'instances' }
LmOverlapRemovalLayout class >> sampleLayout [

	^ self instanceForce
]

{ #category : 'samples' }
LmOverlapRemovalLayout class >> sampleOverlappingBoxes [

	<layoutSample>
	^ self newSample
		  name: 'Large boxes on a ring';
		  description:
			  'A ring of twelve large boxes: the force layout places them overlapping, then they are pushed apart, keeping empty room where they were pushed.';
		  edges: self ringEdges;
		  extents: ((1 to: 12) collect: [ :each |
			   {
				   each.
				   (each * 37 \\ 60 + 50).
				   (each * 23 \\ 40 + 40) } ]);
		  yourself
]

{ #category : 'private' }
LmOverlapRemovalLayout >> compact: aDictionary horizontally: isHorizontal [
	"Shrink the empty space of aDictionary along one axis (one-dimensional compaction): scan the boxes by their left (or top) borders and move each one left (or up) until it is gap apart from every earlier box facing it, or until the border of the drawing. A box facing another one stays on the same side of it, so no overlap appears."

	| low nodes start |
	low := isHorizontal
		       ifTrue: [ [ :box | box left ] ]
		       ifFalse: [ [ :box | box top ] ].
	nodes := aDictionary keys asArray sort: [ :a :b | (low value: (aDictionary at: a)) <= (low value: (aDictionary at: b)) ].
	nodes ifEmpty: [ ^ self ].
	start := low value: (aDictionary at: nodes first).
	nodes doWithIndex: [ :node :index |
		aDictionary at: node put: (self
			 move: (aDictionary at: node)
			 after: ((nodes first: index - 1) collect: [ :each | aDictionary at: each ])
			 from: start
			 horizontally: isHorizontal) ]
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> compacts [

	^ compacts
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> compacts: aBoolean [

	compacts := aBoolean
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'initialization' }
LmOverlapRemovalLayout >> initialize [

	super initialize.
	layout := LmForceLayout new.
	gap := 10.
	compacts := false
]

{ #category : 'private' }
LmOverlapRemovalLayout >> is: aBox facing: anotherBox horizontally: isHorizontal [
	"Answer whether both boxes are closer than gap across the axis: then they must stay gap apart along it."

	^ isHorizontal
		  ifTrue: [ (aBox bottom min: anotherBox bottom) - (aBox top max: anotherBox top) + gap > 0 ]
		  ifFalse: [ (aBox right min: anotherBox right) - (aBox left max: anotherBox left) + gap > 0 ]
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> layout [

	^ layout
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> layout: aLayout [

	layout := aLayout
]

{ #category : 'private' }
LmOverlapRemovalLayout >> move: aBox after: earlierBoxes from: aNumber horizontally: isHorizontal [
	"Answer aBox moved along the axis to aNumber, or gap past the farthest of earlierBoxes facing it (closer than gap to it across the axis)."

	| position |
	position := aNumber.
	earlierBoxes do: [ :other |
		(self is: aBox facing: other horizontally: isHorizontal) ifTrue: [
			position := position max: (isHorizontal
				             ifTrue: [ other right ]
				             ifFalse: [ other bottom ]) + gap ] ].
	^ aBox translateBy: (isHorizontal
		   ifTrue: [ position - aBox left @ 0 ]
		   ifFalse: [ 0 @ (position - aBox top) ])
]

{ #category : 'placing' }
LmOverlapRemovalLayout >> place: aLevel [
	"Let my layout place aLevel, then push its overlapping nodes apart: right in a scan by left borders, then down in a scan by top borders. When I compact, shrink the empty space left, then up."

	| placed boxes placement |
	placed := layout place: aLevel.
	boxes := IdentityDictionary new.
	aLevel nodes do: [ :each | boxes at: each put: (placed boundsOf: each) ].
	self push: boxes horizontally: true.
	self push: boxes horizontally: false.
	compacts ifTrue: [
		self compact: boxes horizontally: true.
		self compact: boxes horizontally: false ].
	placement := LmPlacement on: aLevel.
	placement addAll: placed.
	aLevel nodes do: [ :each | placement at: each put: (boxes at: each) origin ].
	^ placement
]

{ #category : 'private' }
LmOverlapRemovalLayout >> push: aDictionary horizontally: isHorizontal [
	"Scan the boxes of aDictionary by their left (or top) borders; move each one right (or down) past every earlier box it overlaps, gap apart. Horizontally, only the overlaps smaller in x than in y are solved; vertically, all of them."

	| nodes |
	nodes := aDictionary keys asArray sort: [ :a :b |
		         isHorizontal
			         ifTrue: [ (aDictionary at: a) left <= (aDictionary at: b) left ]
			         ifFalse: [ (aDictionary at: a) top <= (aDictionary at: b) top ] ].
	nodes doWithIndex: [ :node :index |
		| moved |
		moved := true.
		[ moved ] whileTrue: [
			moved := false.
			1 to: index - 1 do: [ :earlier |
				| box other dx dy |
				box := aDictionary at: node.
				other := aDictionary at: (nodes at: earlier).
				dx := (box right min: other right) - (box left max: other left) + gap.
				dy := (box bottom min: other bottom) - (box top max: other top) + gap.
				(dx > 0 and: [ dy > 0 and: [ isHorizontal not or: [ dx <= dy ] ] ]) ifTrue: [
					moved := true.
					aDictionary at: node put: (box translateBy: (isHorizontal
						  ifTrue: [ other right + gap - box left @ 0 ]
						  ifFalse: [ 0 @ (other bottom + gap - box top) ])) ] ] ] ]
]
