"
I compute a partition of the nodes below a container: each node gets a span, the part of the breadth (from 0 to 1) proportional to its weight within the span of its parent, and a depth (0 for the children of the container). A layout then draws the spans: as boxes in bands (`LmPartitionLayout`, an icicle) or, later, as arcs in rings (a sunburst).

## Usage

1. A partition layout creates me with `on:weight:` (its container and its weight block for leaves) and asks me for `spans`, then `depth` (how many bands are needed).
2. I am used for one run and thrown away.

## Implementation Notes

- A span is an `Array` of the start and the end along the breadth, fractions of 1, and the depth: `{ start. end. depth }`.
- The weight of a node with children is the sum of theirs, kept in `weights` so that each subtree is weighed once.
"
Class {
	#name : 'LmPartitionRun',
	#superclass : 'Object',
	#instVars : [
		'container',
		'weightBlock',
		'weights',
		'spans'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'instance creation' }
LmPartitionRun class >> on: aContainer weight: aBlock [

	^ self new setContainer: aContainer weight: aBlock
]

{ #category : 'running' }
LmPartitionRun >> depth [
	"Answer how many levels of nodes my container holds: 0 when it has none, 1 when its children are leaves."

	^ self spans inject: 0 into: [ :max :each | max max: each third + 1 ]
]

{ #category : 'instance creation' }
LmPartitionRun >> setContainer: aContainer weight: aBlock [

	container := aContainer.
	weightBlock := aBlock.
	weights := IdentityDictionary new.
	spans := IdentityDictionary new
]

{ #category : 'private' }
LmPartitionRun >> share: aCollectionOfNodes from: aStart to: anEnd depth: anInteger [
	"Share the span from aStart to anEnd among aCollectionOfNodes by weight, in order, at depth anInteger, and go on below each of them within its own span."

	| total start |
	total := aCollectionOfNodes inject: 0 into: [ :sum :each | sum + (self weightOf: each) ].
	start := aStart.
	aCollectionOfNodes do: [ :each |
		| end |
		end := total > 0
			       ifTrue: [ start + ((self weightOf: each) / total * (anEnd - aStart)) ]
			       ifFalse: [ start ].
		spans at: each put: {
			start.
			end.
			anInteger }.
		each isLeaf ifFalse: [
			self
				share: each children
				from: start
				to: end
				depth: anInteger + 1 ].
		start := end ]
]

{ #category : 'running' }
LmPartitionRun >> spans [
	"Answer, for every node below my container, its span: { start. end. depth }, start and end being fractions of the breadth."

	spans ifEmpty: [
		self
			share: container children
			from: 0
			to: 1
			depth: 0 ].
	^ spans
]

{ #category : 'weighing' }
LmPartitionRun >> weightOf: aNode [
	"Answer the weight of aNode: that of its model for a leaf (a negative weight counts as 0), the sum of the weights of its children otherwise."

	^ weights at: aNode ifAbsentPut: [
		  aNode isLeaf
			  ifTrue: [ (weightBlock value: aNode model) max: 0 ]
			  ifFalse: [ aNode children inject: 0 into: [ :sum :each | sum + (self weightOf: each) ] ] ]
]
