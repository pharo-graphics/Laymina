"
I put one node of a level in the middle and the others on a circle around it, as `LmCircleLayout` does (see its comment for the circle). By default the middle node is the one with the most neighbors, which suits a graph where one node is joined to most others (a star, a hub and its satellites).

```
              b
          a       c
                           the hub (most neighbors)
        h     [hub]    d   in the middle, the others
                           on a circle around it
          g       e
              f
```

## Examples

```
LmBlocGraphBuilder exampleCenteredCircle
```

## Design Rationale

- **The middle node is chosen, not given.** `center` is `#mostConnected` (the default; the first of them on a tie) or `#first`, so the layout stays a parameter-only object, shareable between containers, like the others.
- **Room for the middle node.** The circle is the smallest that keeps the nodes around apart and keeps each of them at least half of its diagonal, half of the diagonal of the middle node and `gap` from the middle, so a large middle node never touches them.

## Usage

1. Users create me (`LmCenteredCircleLayout new`, `instanceFirstInTheMiddle`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters: those of `LmCircleLayout` (`sweepAngle` makes an arc around the middle node), and `center` (`#mostConnected`): which node goes in the middle.
3. I keep no state between two calls of `place:`.

## Implementation Notes

- The ring is placed by `LmCircleLayout>>placeRingOf:in:atLeast:` on a level of the other nodes without edges (`levelOf:without:`), with the clearance of the middle node as the smallest radius.
- A level of one node is placed as by my superclass.

## Invariants and Assumptions

- The middle node is at the center of the circle; all other centers are at the same distance from it.
"
Class {
	#name : 'LmCenteredCircleLayout',
	#superclass : 'LmCircleLayout',
	#instVars : [
		'center'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmCenteredCircleLayout class >> description [

	^ 'Puts one node in the middle, by default the one with the most neighbors, and the others on a circle around it, as the circle layout does; the circle is large enough to keep the gap between the middle node and the others.'
]

{ #category : 'instances' }
LmCenteredCircleLayout class >> instanceFirstInTheMiddle [
	"A circle around the first node rather than the most connected one."

	<sampleInstance>
	^ self new
		  center: #first;
		  yourself
]

{ #category : 'describing' }
LmCenteredCircleLayout class >> layoutName [

	^ 'Circle around a node'
]

{ #category : 'describing' }
LmCenteredCircleLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder choice: #center)
		label: 'Center';
		choices: #( #mostConnected #first );
		default: #mostConnected;
		help: 'Which node goes in the middle: the one with the most neighbors, or the first one.'
]

{ #category : 'samples' }
LmCenteredCircleLayout class >> sampleSmall [
	"Answer ten Collection classes and their superclass edges: SequenceableCollection, the first of the classes with three neighbors, goes in the middle."

	^ self sampleOn: (self sampleGraphOf: self tenCollectionClasses)
]

{ #category : 'accessing' }
LmCenteredCircleLayout >> center [
	"Answer how the node in the middle is chosen: #mostConnected or #first."

	^ center
]

{ #category : 'accessing' }
LmCenteredCircleLayout >> center: aSymbol [

	center := aSymbol
]

{ #category : 'placing' }
LmCenteredCircleLayout >> centerNodeOf: aLevel [
	"Answer the node to put in the middle: the first one, or the one with the most neighbors (the first of them on a tie)."

	^ center = #first
		  ifTrue: [ aLevel nodes first ]
		  ifFalse: [ aLevel nodes detectMax: [ :each | (aLevel neighborsOf: each) size ] ]
]

{ #category : 'initialization' }
LmCenteredCircleLayout >> initialize [

	super initialize.
	center := #mostConnected
]

{ #category : 'placing' }
LmCenteredCircleLayout >> levelOf: aLevel without: aNode [
	"Answer a level of the other nodes of aLevel with the edges between them, which the order of the ring may take into account."

	^ aLevel restrictedTo: (aLevel nodes copyWithout: aNode)
]

{ #category : 'placing' }
LmCenteredCircleLayout >> place: aLevel [
	"Put the center node in the middle and the other nodes around it, as my superclass does, on a circle large enough to keep the gap between them and the center node."

	| placement hub ring clearance |
	aLevel size < 2 ifTrue: [ ^ super place: aLevel ].
	placement := LmPlacement on: aLevel.
	hub := self centerNodeOf: aLevel.
	placement centerAt: hub put: 0 @ 0.
	ring := self levelOf: aLevel without: hub.
	clearance := ring nodes inject: 0 into: [ :max :each | max max: (aLevel extentOf: hub) r + (aLevel extentOf: each) r / 2 + gap ].
	self placeRingOf: ring in: placement atLeast: (minimumRadius max: clearance).
	^ placement
]
