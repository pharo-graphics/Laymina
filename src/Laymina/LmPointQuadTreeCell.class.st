"
I am a square cell of an `LmPointQuadTree`: a leaf holding points with their mass, or a node with four quadrants (top-left, top-right, bottom-left, bottom-right). Either way I keep the total mass and the mass-weighted sum of the points below me.

## Examples

```
LmPointQuadTreeCell instanceEmpty
```

## Usage

`LmPointQuadTree` creates the root cell; cells create their quadrants when a leaf holds two points (`splitAtDepth:`). Only the tree talks to me.

## Invariants and Assumptions

- A leaf has no quadrants; a split cell has four and no points of its own.
"
Class {
	#name : 'LmPointQuadTreeCell',
	#superclass : 'Object',
	#instVars : [
		'bounds',
		'mass',
		'weightedSum',
		'bodies',
		'quadrants'
	],
	#category : 'Laymina-Spatial',
	#package : 'Laymina',
	#tag : 'Spatial'
}

{ #category : 'instance creation' }
LmPointQuadTreeCell class >> bounds: aRectangle [

	^ self new setBounds: aRectangle
]

{ #category : 'instances' }
LmPointQuadTreeCell class >> instanceEmpty [

	<sampleInstance>
	^ self bounds: (0 @ 0 extent: 64 @ 64)
]

{ #category : 'constants' }
LmPointQuadTreeCell class >> maximumDepth [
	"Below this depth points share a leaf instead of splitting it again, which bounds the tree when points coincide."

	^ 32
]

{ #category : 'adding' }
LmPointQuadTreeCell >> add: aPoint mass: aNumber depth: anInteger [
	"Add a point carrying aNumber of mass below me. A leaf splits when it holds two points, unless anInteger reached the maximum depth (then coincident points share the leaf)."

	mass := mass + aNumber.
	weightedSum := weightedSum + (aPoint * aNumber).
	self isLeaf ifFalse: [ ^ (self quadrantFor: aPoint) add: aPoint mass: aNumber depth: anInteger + 1 ].
	bodies add: aPoint -> aNumber.
	(bodies size > 1 and: [ anInteger < self class maximumDepth ]) ifTrue: [ self splitAtDepth: anInteger ]
]

{ #category : 'enumerating' }
LmPointQuadTreeCell >> approximationsAt: aPoint theta: aNumber do: aBlock [
	"Evaluate aBlock with a position and a mass for each group of points seen from aPoint: a whole cell when its size divided by its distance to aPoint is below aNumber, single points otherwise. Points lying exactly at aPoint are skipped."

	| center distance |
	mass isZero ifTrue: [ ^ self ].
	self isLeaf ifTrue: [ ^ bodies do: [ :each | each key = aPoint ifFalse: [ aBlock value: each key value: each value ] ] ].
	center := self centerOfMass.
	distance := center distanceTo: aPoint.
	(distance > 0 and: [ bounds width / distance < aNumber ]) ifTrue: [ ^ aBlock value: center value: mass ].
	quadrants do: [ :each | each approximationsAt: aPoint theta: aNumber do: aBlock ]
]

{ #category : 'enumerating' }
LmPointQuadTreeCell >> bodiesDo: aBlock [
	"Evaluate aBlock with each point and its mass."

	bodies do: [ :each | aBlock value: each key value: each value ].
	quadrants do: [ :each | each bodiesDo: aBlock ]
]

{ #category : 'accessing' }
LmPointQuadTreeCell >> bounds [

	^ bounds
]

{ #category : 'accessing' }
LmPointQuadTreeCell >> centerOfMass [
	"Answer the mass-weighted mean of the points below me; the center of my bounds when I hold no mass."

	mass isZero ifTrue: [ ^ bounds floatCenter ].
	^ weightedSum / mass
]

{ #category : 'accessing' }
LmPointQuadTreeCell >> isLeaf [

	^ quadrants isEmpty
]

{ #category : 'accessing' }
LmPointQuadTreeCell >> mass [

	^ mass
]

{ #category : 'adding' }
LmPointQuadTreeCell >> quadrantFor: aPoint [

	| center |
	center := bounds floatCenter.
	aPoint y < center y ifTrue: [
		^ aPoint x < center x
			  ifTrue: [ quadrants first ]
			  ifFalse: [ quadrants second ] ].
	^ aPoint x < center x
		  ifTrue: [ quadrants third ]
		  ifFalse: [ quadrants fourth ]
]

{ #category : 'initialization' }
LmPointQuadTreeCell >> setBounds: aRectangle [

	bounds := aRectangle.
	mass := 0.
	weightedSum := 0 @ 0.
	bodies := OrderedCollection new.
	quadrants := #(  )
]

{ #category : 'adding' }
LmPointQuadTreeCell >> splitAtDepth: anInteger [

	| center moved |
	center := bounds floatCenter.
	quadrants := {
		             (self class bounds: (bounds origin corner: center)).
		             (self class bounds: (center x @ bounds top corner: bounds right @ center y)).
		             (self class bounds: (bounds left @ center y corner: center x @ bounds bottom)).
		             (self class bounds: (center corner: bounds corner)) }.
	moved := bodies.
	bodies := OrderedCollection new.
	moved do: [ :each | (self quadrantFor: each key) add: each key mass: each value depth: anInteger + 1 ]
]
