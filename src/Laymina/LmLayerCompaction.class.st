"
I compact the layers of a drawing of `LmSugiyamaLayout` once its vertices have coordinates (backlog M5, ELK's one-dimensional compaction along the edges): each vertex moves up toward the layer before, until it is the layer gap below the vertices above it, instead of below the tallest vertex of that layer. Edges get shorter where node heights differ.

```
   rows (coordinates)           compacted (me)

   +---+  +---+                 +---+  +---+
   | a |  | b |                 | a |  | b |
   +---+  |   |                 +---+  |   |
     |    |   |                   |    |   |
     |    |   |                 +---+  |   |
     |    |   |                 | c |  |   |
     |    +---+                 +---+  +---+
     |      |                     |      |
   +---+  +---+                   |    +---+
   | c |  | d |                   |    | d |
   +---+  +---+                   |    +---+
     |                            |
   +---+                        +---+
   | e |                        | e |
   +---+                        +---+
   c waits below b              c only waits below a; d still below b
```

## Examples

```
LmLayerCompaction exampleLongEdge
```

## Design Rationale

- I only move vertices up (toward the layer before), never across: the order of every layer and the x of every vertex stay as coordinate assignment left them, so long edges keep the straight lines of Brandes and Koepf.
- A vertex waits for the vertices above it that it faces (closer than the node gap across the layers) and for its predecessors, so it stays below them and every edge still points down; the vertices of earlier layers it does not face may end lower than it. The layers are then no longer straight rows, as in ELK and unlike dot.
- The first layer stays where it is; the others are done top-down, so each vertex is final when the next layers look at it.
- An edge between two vertices that do not face each other may now pass by a vertex moved up beside it: compaction does not route edges around nodes.

## Usage

1. `LmSugiyamaLayout>>compactLayersOf:centers:` (from `placeComponent:clusters:`) creates me with `layering:centers:layerGap:gap:` when its `compactsLayers` is on, after coordinate assignment, and sends `run`; the bends of long edges are the centers of dummies, so they follow.
2. I change the centers I was given (vertex -> center) in place, and I am thrown away.
3. I work in the top-down frame of the phases; `LmSugiyamaLayout` maps the result to its orientation afterwards. I am not used with clusters, whose borders need the room of straight rows.

## Implementation Notes

Each vertex is checked against all the vertices of earlier layers: quadratic in the number of vertices, fine for a few hundred nodes; a sweep by x would make it faster for large graphs.

"
Class {
	#name : 'LmLayerCompaction',
	#superclass : 'Object',
	#instVars : [
		'layering',
		'centers',
		'layerGap',
		'gap'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmLayerCompaction class >> exampleLongEdge [
	"Inspect the centers of a layering with a long edge once compacted."

	<example>
	| compaction |
	compaction := self instanceLongEdge.
	compaction run.
	^ compaction centers inspect
]

{ #category : 'instances' }
LmLayerCompaction class >> instanceLongEdge [
	"A compaction of the layering with a long edge of LmLayering class>>instanceWithLongEdge, on the coordinates of Brandes and Koepf, not run yet."

	<sampleInstance>
	| layering |
	layering := LmLayering instanceWithLongEdge.
	^ self
		  layering: layering
		  centers: (LmBrandesKoepfCoordinateAssigner new centersOf: layering nodeGap: 20 layerGap: 40)
		  layerGap: 40
		  gap: 20
]

{ #category : 'instance creation' }
LmLayerCompaction class >> layering: aLayering centers: aDictionary layerGap: aLayerGap gap: aGap [

	^ self new
		  setLayering: aLayering
		  centers: aDictionary
		  layerGap: aLayerGap
		  gap: aGap;
		  yourself
]

{ #category : 'private' }
LmLayerCompaction >> bottomOf: aVertex [

	^ (centers at: aVertex) y + ((layering extentOf: aVertex) y / 2)
]

{ #category : 'accessing' }
LmLayerCompaction >> centers [

	^ centers
]

{ #category : 'private' }
LmLayerCompaction >> is: aVertex facing: anotherVertex [
	"Answer whether both vertices are closer than gap across the layers, so that one must stay layerGap below the other."

	| left right |
	left := (self leftOf: aVertex) max: (self leftOf: anotherVertex).
	right := (self rightOf: aVertex) min: (self rightOf: anotherVertex).
	^ right - left + gap > 0
]

{ #category : 'private' }
LmLayerCompaction >> leftOf: aVertex [

	^ (centers at: aVertex) x - ((layering extentOf: aVertex) x / 2)
]

{ #category : 'private' }
LmLayerCompaction >> moveUp: aVertex below: placedVertices from: aNumber [
	"Put the top of aVertex layerGap below the lowest of placedVertices that it faces (closer than gap across) or that it follows (its predecessors), or at aNumber when there is none."

	| top predecessors |
	top := aNumber.
	predecessors := layering predecessorsOf: aVertex.
	placedVertices do: [ :other |
		((self is: aVertex facing: other) or: [ predecessors identityIncludes: other ]) ifTrue: [
			top := top max: (self bottomOf: other) + layerGap ] ].
	centers at: aVertex put: (centers at: aVertex) x @ (top + ((layering extentOf: aVertex) y / 2))
]

{ #category : 'private' }
LmLayerCompaction >> rightOf: aVertex [

	^ (centers at: aVertex) x + ((layering extentOf: aVertex) x / 2)
]

{ #category : 'running' }
LmLayerCompaction >> run [
	"Keep the first layer where it is; move every vertex of the next layers, top-down, up to layerGap below the lowest of the vertices above it that it faces or that it follows."

	| placed start |
	layering layers ifEmpty: [ ^ self ].
	placed := OrderedCollection new.
	start := layering layers first inject: Float infinity into: [ :min :each | min min: (self topOf: each) ].
	layering layers doWithIndex: [ :layer :index |
		index > 1 ifTrue: [ layer do: [ :each | self moveUp: each below: placed from: start ] ].
		placed addAll: layer ]
]

{ #category : 'initialization' }
LmLayerCompaction >> setLayering: aLayering centers: aDictionary layerGap: aLayerGap gap: aGap [

	layering := aLayering.
	centers := aDictionary.
	layerGap := aLayerGap.
	gap := aGap
]

{ #category : 'private' }
LmLayerCompaction >> topOf: aVertex [

	^ (centers at: aVertex) y - ((layering extentOf: aVertex) y / 2)
]
