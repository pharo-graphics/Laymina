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
LmOverlapRemovalLayout exampleForce
```

## Design Rationale

- Two passes over the nodes, in the order of their left borders, then of their top borders. The first pass pushes a node to the right of each earlier node it overlaps by less in x than in y; the second pushes it below each earlier node it still overlaps. The second pass leaves no overlap. Nodes only move right or down, and of two nodes I separate, the one before stays before; two nodes that never overlapped may change order, when one of them is pushed past the other.
- Each overlap is solved along the axis where it is smaller, so the drawing grows as little as it can in the direction it was already dense.
- Only overlapping nodes move; a placement without overlap comes out unchanged. I do not shrink empty space (compaction).
- Waypoints of my layout are kept as they are: a bend may end up inside a moved node. Use me with layouts that give no waypoints, or route edges straight.

## Usage

1. Users create me (`LmOverlapRemovalLayout new`), give me a layout (`layout:`, a force layout by default) and a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`: `layout`, the layout I run first; `gap` (10), the space I keep between two nodes I separate.
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmOverlapRemovalLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'layout',
		'gap'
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
LmOverlapRemovalLayout class >> exampleForce [
	"Inspect the medium sample laid out by a crowded force layout, its overlaps removed."

	<example>
	^ self sampleMedium computeLayout inspect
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
		help: 'Space kept between two nodes that are pushed apart.'
]

{ #category : 'instances' }
LmOverlapRemovalLayout class >> sampleLayout [

	^ self instanceForce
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
	gap := 10
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> layout [

	^ layout
]

{ #category : 'accessing' }
LmOverlapRemovalLayout >> layout: aLayout [

	layout := aLayout
]

{ #category : 'placing' }
LmOverlapRemovalLayout >> place: aLevel [
	"Let my layout place aLevel, then push its overlapping nodes apart: right in a scan by left borders, then down in a scan by top borders."

	| placed boxes placement |
	placed := layout place: aLevel.
	boxes := IdentityDictionary new.
	aLevel nodes do: [ :each | boxes at: each put: (placed boundsOf: each) ].
	self push: boxes horizontally: true.
	self push: boxes horizontally: false.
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
