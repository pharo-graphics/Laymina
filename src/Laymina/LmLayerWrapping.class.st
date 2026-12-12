"
I wrap a long and thin drawing of `LmSugiyamaLayout` (backlog M4, ELK's graph wrapping) once its vertices have coordinates: I cut its layers into chunks of consecutive layers and put the chunks side by side, tops aligned, so that the drawing comes close to a target aspect ratio (width / height). An edge crossing a cut goes down below its chunk, up in the gap to the right of the chunk, and over the next chunk to its target.

```
   one long column                wrapped in 2 chunks

     [a]                           [a]  +--->  [d]
      |                             |   |       |
     [b]                           [b]  |      [e]
      |                             |   |       |
     [c]                           [c]  |
      |                             |   |
     [d]                            +---+
      |
     [e]
```

## Examples

```
LmLayerWrapping exampleLongChain
```

## Design Rationale

- **Chunks of whole layers.** I never split a layer, so each chunk is a smaller layered drawing, and its order and coordinates stay as crossing reduction and coordinate assignment left them; I only translate chunks.
- **How many chunks.** The number of chunks whose drawing (k chunks side by side, as tall as the tallest) has an aspect ratio closest to the target, measured as the absolute logarithm of their quotient so that twice too wide weighs as twice too tall.
- **Where to cut.** For each cut, the boundaries between layers near the ideal height (equal chunks) are candidates; the one crossed by the fewest connections wins, then the one closest to the ideal height (ELK chooses cuts with few edges too).
- **Detours, not straight lines.** An edge crossing a cut would run diagonally over the drawing; `detourFrom:to:` answers four bends around the chunks instead. The lanes are half a gap below the chunk it leaves and above the tops, and the gap between chunks.

## Usage

1. `LmSugiyamaLayout>>wrapLayersOf:centers:` creates me with `layering:centers:aspectRatio:gap:` when its `aspectRatio` is positive, after coordinate assignment, and sends `run`; I move the centers I was given (vertex -> center, top-down frame) in place.
2. `LmSugiyamaLayout>>placementOf:centers:layering:mapping:` then asks me `detourFrom:to:` for each two consecutive points of a route, to add the bends around the chunks.
3. I am not used with clusters, compacted layers or a maximum layer width, which move vertices in their own ways.

## Invariants and Assumptions

- Centers are in the top-down frame of the phases: layers are rows, top to bottom.
- After `run`, every chunk starts at the same top.
"
Class {
	#name : 'LmLayerWrapping',
	#superclass : 'Object',
	#instVars : [
		'layering',
		'centers',
		'aspectRatio',
		'gap',
		'chunks',
		'top',
		'bottoms',
		'rights',
		'shiftList',
		'chunkBottoms'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmLayerWrapping class >> exampleLongChain [
	"Inspect a chain of twelve nodes laid out in layers and wrapped into a square drawing: three columns of four nodes, the edges between columns going around them."

	<example>
	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: 12) extent: [ :each | 40 @ 20 ] children: [ :each | #(  ) ].
	1 to: 11 do: [ :each | graph addEdgeFromModel: each toModel: each + 1 ].
	graph router: LmPolylineRouter new.
	graph layout: (LmSugiyamaLayout new
		 aspectRatio: 1;
		 yourself).
	^ graph computeLayout inspect
]

{ #category : 'instance creation' }
LmLayerWrapping class >> layering: aLayering centers: aDictionary aspectRatio: aNumber gap: aGap [

	^ self new
		  setLayering: aLayering
		  centers: aDictionary
		  aspectRatio: aNumber
		  gap: aGap
]

{ #category : 'private' }
LmLayerWrapping >> bottomOf: aVertex [

	^ (centers at: aVertex) y + ((layering extentOf: aVertex) y / 2)
]

{ #category : 'private' }
LmLayerWrapping >> chunkAt: aPoint [
	"Answer the index of the chunk aPoint, a point of the drawing before wrapping, belongs to, by its y."

	chunkBottoms doWithIndex: [ :bottom :index | aPoint y <= bottom ifTrue: [ ^ index ] ].
	^ chunkBottoms size
]

{ #category : 'accessing' }
LmLayerWrapping >> chunks [
	"Answer the chunks I chose: arrays of consecutive layer indexes; empty when I do not wrap."

	^ chunks
]

{ #category : 'private' }
LmLayerWrapping >> chunksFor: aCount spans: someSpans [
	"Answer the chunks of aCount: arrays of consecutive layer indexes."

	| cuts start |
	cuts := (self cutsFor: aCount spans: someSpans) , { someSpans size }.
	start := 1.
	^ cuts collect: [ :last |
		  | chunk |
		  chunk := (start to: last) asArray.
		  start := last + 1.
		  chunk ]
]

{ #category : 'private' }
LmLayerWrapping >> crossingsAfter: anIndex [
	"Answer how many connections go from layer anIndex to the next one."

	^ (layering layers at: anIndex) inject: 0 into: [ :sum :each | sum + (layering successorsOf: each) size ]
]

{ #category : 'private' }
LmLayerWrapping >> cutsFor: aCount spans: someSpans [
	"Answer the indexes of the last layers of the first aCount - 1 chunks: for each cut, the boundary near the ideal height crossed by the fewest connections, then the closest to that height."

	| height first cuts previous |
	first := someSpans first x.
	height := someSpans last y - first.
	cuts := OrderedCollection new.
	previous := 0.
	1 to: aCount - 1 do: [ :cut |
		| ideal window range candidates best |
		ideal := first + (height * cut / aCount).
		window := height / aCount / 4.
		range := (previous + 1 to: (someSpans size - (aCount - cut) max: previous + 1)) asArray.
		candidates := range select: [ :index | ((someSpans at: index) y - ideal) abs <= window ].
		candidates ifEmpty: [ candidates := { (range detectMin: [ :index | ((someSpans at: index) y - ideal) abs ]) } ].
		best := candidates detectMin: [ :index | (self crossingsAfter: index) * height * 4 + ((someSpans at: index) y - ideal) abs ].
		cuts add: best.
		previous := best ].
	^ cuts asArray
]

{ #category : 'routing' }
LmLayerWrapping >> detourFrom: aPoint to: anotherPoint [
	"Answer the bends an edge needs between aPoint and anotherPoint, two consecutive points of its route before wrapping: none in one chunk; when anotherPoint is in a later chunk, down below the chunk of aPoint, up in the gap after it, along above the tops, and down to anotherPoint; the same backward when it is in an earlier chunk. An edge crossing several cuts at once goes through the gap after the chunk of its upper end."

	| from to start end below above lane |
	self wraps ifFalse: [ ^ #(  ) ].
	from := self chunkAt: aPoint.
	to := self chunkAt: anotherPoint.
	from = to ifTrue: [ ^ #(  ) ].
	start := self transform: aPoint.
	end := self transform: anotherPoint.
	below := (bottoms at: (from min: to)) + (gap / 2).
	above := top - (gap / 2).
	lane := (rights at: (from min: to)) + (gap / 2).
	^ from < to
		  ifTrue: [
			  {
				  (start x @ below).
				  (lane @ below).
				  (lane @ above).
				  (end x @ above) } ]
		  ifFalse: [
			  {
				  (start x @ above).
				  (lane @ above).
				  (lane @ below).
				  (end x @ below) } ]
]

{ #category : 'private' }
LmLayerWrapping >> layerSpans [
	"Answer, for each layer, its top and bottom."

	^ layering layers collect: [ :layer |
		  (layer inject: Float infinity into: [ :min :each | min min: (self topOf: each) ])
		  @ (layer inject: Float infinity negated into: [ :max :each | max max: (self bottomOf: each) ]) ]
]

{ #category : 'private' }
LmLayerWrapping >> leftOf: aVertex [

	^ (centers at: aVertex) x - ((layering extentOf: aVertex) x / 2)
]

{ #category : 'private' }
LmLayerWrapping >> misfitOf: someChunks spans: someSpans width: aWidth [
	"Answer how far the drawing of someChunks side by side is from my aspect ratio: the absolute logarithm of their quotient."

	| height width |
	height := someChunks inject: 0 into: [ :max :each | max max: (someSpans at: each last) y - (someSpans at: each first) x ].
	width := someChunks size * aWidth + (someChunks size - 1 * gap).
	height <= 0 ifTrue: [ ^ Float infinity ].
	^ (width / height / aspectRatio) ln abs
]

{ #category : 'private' }
LmLayerWrapping >> placeChunksOf: someSpans left: aLeft width: aWidth [
	"Note, for each chunk, where its layers end before wrapping (chunkBottoms, cut halfway in the gap after it), how it moves, and its bottom and right side once moved."

	top := someSpans first x.
	shiftList := OrderedCollection new.
	chunkBottoms := OrderedCollection new.
	bottoms := OrderedCollection new.
	rights := OrderedCollection new.
	chunks doWithIndex: [ :chunk :index |
		| shift |
		shift := index - 1 * (aWidth + gap) @ (top - (someSpans at: chunk first) x).
		shiftList add: shift.
		chunkBottoms add: (chunk last < someSpans size
			 ifTrue: [ (someSpans at: chunk last) y + (someSpans at: chunk last + 1) x / 2 ]
			 ifFalse: [ Float infinity ]).
		bottoms add: (someSpans at: chunk last) y + shift y.
		rights add: aLeft + aWidth + shift x ]
]

{ #category : 'private' }
LmLayerWrapping >> rightOf: aVertex [

	^ (centers at: aVertex) x + ((layering extentOf: aVertex) x / 2)
]

{ #category : 'running' }
LmLayerWrapping >> run [
	"Choose the chunks and where each one goes: to the right of the previous one, tops aligned. The centers are not changed: transform: and detourFrom:to: map the points of the drawing."

	| spans vertices left width best |
	chunks := #(  ).
	spans := self layerSpans.
	(spans size < 2 or: [ aspectRatio <= 0 ]) ifTrue: [ ^ self ].
	vertices := layering layers flatCollect: [ :each | each ].
	left := vertices inject: Float infinity into: [ :min :each | min min: (self leftOf: each) ].
	width := (vertices inject: Float infinity negated into: [ :max :each | max max: (self rightOf: each) ]) - left.
	best := (1 to: spans size)
		        inject: {
			        Float infinity.
			        #(  ) }
		        into: [ :found :count |
			        | candidate misfit |
			        candidate := self chunksFor: count spans: spans.
			        misfit := self misfitOf: candidate spans: spans width: width.
			        misfit < found first
				        ifTrue: [
					        {
						        misfit.
						        candidate } ]
				        ifFalse: [ found ] ].
	best second size < 2 ifTrue: [ ^ self ].
	chunks := best second.
	self placeChunksOf: spans left: left width: width
]

{ #category : 'initialization' }
LmLayerWrapping >> setLayering: aLayering centers: aDictionary aspectRatio: aNumber gap: aGap [

	layering := aLayering.
	centers := aDictionary.
	aspectRatio := aNumber.
	gap := aGap.
	chunks := #(  )
]

{ #category : 'private' }
LmLayerWrapping >> topOf: aVertex [

	^ (centers at: aVertex) y - ((layering extentOf: aVertex) y / 2)
]

{ #category : 'routing' }
LmLayerWrapping >> transform: aPoint [
	"Answer where aPoint, a point of the drawing before wrapping (top-down frame), goes: moved with its chunk."

	self wraps ifFalse: [ ^ aPoint ].
	^ aPoint + (shiftList at: (self chunkAt: aPoint))
]

{ #category : 'routing' }
LmLayerWrapping >> transformRoute: aSequenceOfPoints [
	"Answer the points of a route before wrapping (its ends included) moved with their chunks, with a detour (detourFrom:to:) between two consecutive points in different chunks."

	| moved |
	self wraps ifFalse: [ ^ aSequenceOfPoints asArray ].
	moved := OrderedCollection new.
	aSequenceOfPoints doWithIndex: [ :each :index |
		index > 1 ifTrue: [ moved addAll: (self detourFrom: (aSequenceOfPoints at: index - 1) to: each) ].
		moved add: (self transform: each) ].
	^ moved asArray
]

{ #category : 'testing' }
LmLayerWrapping >> wraps [

	^ chunks size > 1
]
