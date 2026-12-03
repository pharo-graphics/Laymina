"
I put the nodes of a level on an oval, in level order: I place them on a circle as `LmCircleLayout` does (see its comment), then stretch it across or down to `aspectRatio`, the width of the oval divided by its height.

```
   circle (LmCircleLayout)     stretched to aspectRatio 2
          a                            a
       d     b              d                     b
          c                            c
```

## Examples

```
LmBlocGraphBuilder exampleOval
```

## Design Rationale

- **Stretching keeps the gaps.** Scaling one axis by a factor of at least 1 only moves centers apart, so nodes that kept their gap on the circle keep it on the oval: no new spacing computation is needed. A ratio below 1 stretches the height instead of shrinking the width.
- The oval is therefore never smaller than the circle: nodes near the long ends get more room than they need.

## Usage

1. Users create me (`LmOvalLayout new`, `instanceTall`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters: those of `LmCircleLayout`, and `aspectRatio` (2): 2 is twice as wide as tall, 0.5 twice as tall as wide, 1 a circle.
3. I keep no state between two calls of `place:`.
"
Class {
	#name : 'LmOvalLayout',
	#superclass : 'LmCircleLayout',
	#instVars : [
		'aspectRatio'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmOvalLayout class >> description [

	^ 'Puts the nodes on an oval, in their order: the circle layout stretched across or down to the aspect ratio, so nodes keep at least the gap between them.'
]

{ #category : 'instances' }
LmOvalLayout class >> instanceTall [
	"An oval twice as tall as wide."

	<sampleInstance>
	^ self new
		  aspectRatio: 0.5;
		  yourself
]

{ #category : 'describing' }
LmOvalLayout class >> layoutName [

	^ 'Oval'
]

{ #category : 'describing' }
LmOvalLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #aspectRatio)
		label: 'Aspect ratio';
		default: 2;
		minimum: 0.1;
		help: 'Width of the oval divided by its height: 2 is twice as wide as tall, 0.5 twice as tall as wide, 1 a circle.'
]

{ #category : 'accessing' }
LmOvalLayout >> aspectRatio [
	"Answer the width of the oval divided by its height."

	^ aspectRatio
]

{ #category : 'accessing' }
LmOvalLayout >> aspectRatio: aNumber [

	aspectRatio := aNumber
]

{ #category : 'initialization' }
LmOvalLayout >> initialize [

	super initialize.
	aspectRatio := 2
]

{ #category : 'placing' }
LmOvalLayout >> place: aLevel [
	"Place the nodes on a circle, then stretch it across (aspect ratio above 1) or down (below 1). Stretching only moves centers apart, so nodes still keep their gap."

	| placement scale |
	placement := super place: aLevel.
	scale := aspectRatio >= 1
		         ifTrue: [ aspectRatio @ 1 ]
		         ifFalse: [ 1 @ (1 / aspectRatio) ].
	aLevel nodes do: [ :each | placement centerAt: each put: (placement centerOf: each) * scale ].
	^ placement
]
