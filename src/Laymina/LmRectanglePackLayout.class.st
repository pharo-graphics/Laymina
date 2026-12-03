"
I pack the nodes of a level tightly, largest first, each where the whole packing stays closest to a rectangle of a given shape (`aspectRatio`, width over height). Edges are ignored. See `LmLayout` for what all layouts share.

```
   +--------+----+--+
   | AAAAAA | BB |c |      largest first, each node where the
   | AAAAAA | BB +--+      packing stays closest to a rectangle
   +----+---+-+--+         of shape aspectRatio; edges ignored
   | DD | e   |
   +----+-----+
```

## Examples

```
LmRectanglePackLayout exampleWide.
LmBlocGraphBuilder exampleRectanglePack
```

## Design Rationale

- **Absolute gap and aspect ratio.** Roassal's `RSRectanglePackLayout` takes its gap as a share of the average node size and its shape as an angle; mine are a distance, as in the other Laymina layouts, and a width over height ratio, easier to read than an angle.
- **Largest first** (by half perimeter): small nodes fill the holes the large ones leave.
- The work is done by an `LmRectanglePackRun`, so that I only hold parameters.

## Usage

1. Users create me (`LmRectanglePackLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `gap` (10): smallest space between two nodes.
	- `aspectRatio` (1.0): width divided by height of the rectangle the packing tends to.
3. I keep no state between two calls of `place:`.

## Implementation Notes

See `LmRectanglePackRun` for the algorithm (free spaces as maximal rectangles). It packs 300 nodes in about 25 ms and 1,000 in about 160 ms; the packed nodes cover about 85 to 93% of their bounds.

## Invariants and Assumptions

- Nodes never overlap and keep at least `gap` between them.
"
Class {
	#name : 'LmRectanglePackLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'aspectRatio'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmRectanglePackLayout class >> description [

	^ 'Packs the nodes tightly, largest first, each where the whole stays closest to a rectangle of the given aspect ratio. Edges are ignored.'
]

{ #category : 'examples' }
LmRectanglePackLayout class >> exampleWide [
	"Inspect a class hierarchy packed into a rectangle twice as wide as high."

	<example>
	| graph |
	graph := LmGraph instanceCollectionHierarchy.
	graph layout: self instanceWide.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmRectanglePackLayout class >> instanceWide [
	"A packing tending to a rectangle twice as wide as high."

	<sampleInstance>
	^ self new
		  aspectRatio: 2;
		  yourself
]

{ #category : 'describing' }
LmRectanglePackLayout class >> layoutName [

	^ 'Rectangle packing'
]

{ #category : 'describing' }
LmRectanglePackLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #gap)
		label: 'Gap';
		default: 10;
		minimum: 0;
		help: 'Smallest space between two nodes.'.
	(aBuilder number: #aspectRatio)
		label: 'Aspect ratio';
		default: 1.0;
		minimum: 0.1;
		maximum: 10;
		help: 'Width divided by height of the rectangle the packing tends to: 1 for a square, 2 for twice as wide as high.'
]

{ #category : 'describing' }
LmRectanglePackLayout class >> usesEdges [

	^ false
]

{ #category : 'accessing' }
LmRectanglePackLayout >> aspectRatio [

	^ aspectRatio
]

{ #category : 'accessing' }
LmRectanglePackLayout >> aspectRatio: aNumber [

	aspectRatio := aNumber
]

{ #category : 'accessing' }
LmRectanglePackLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmRectanglePackLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'initialization' }
LmRectanglePackLayout >> initialize [

	super initialize.
	gap := 10.
	aspectRatio := 1.0
]

{ #category : 'placing' }
LmRectanglePackLayout >> place: aLevel [
	"Pack the nodes of aLevel, largest first, keeping gap between them."

	^ (LmRectanglePackRun on: aLevel gap: gap aspectRatio: aspectRatio) placement
]
