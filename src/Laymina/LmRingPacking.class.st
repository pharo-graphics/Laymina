"
I place nodes around a circle as close as possible to target angles, in a given order, keeping the separation each node needs from the next one: the circular counterpart of packing a layer within a width. `LmFocusLayout` uses me to turn its rings toward the neighbors of their nodes (angle relaxation).

```
   targets            packed (0.5 apart at least)
     ****                *   *   *   *
   0 .. 0.3            -0.6 -0.1 0.4 0.9    spread around their mean
```

## Examples

```
LmRingPacking exampleCrowded
```

## Design Rationale

- **Cut, then solve on a line.** The ring is cut at the widest gap between targets, so targets on both sides of pi stay together; the angles are then unwrapped in increasing order.
- **Least squares with separations.** Subtracting the cumulated separations turns ""each at least its separation after the previous one"" into ""non-decreasing""; the closest non-decreasing sequence in least squares is found by pooling adjacent violators (`increasingFit:`), linear in the number of nodes. Crowded nodes thus spread evenly around the mean of their targets.
- **Closing the ring.** The last node must stay its separation before the first one, around: when the solution spans too much, it is squeezed around its middle to the slack left by the separations (2 pi minus their sum). This is not the least-squares optimum of the closed problem, but keeps every separation.
- The separations are angles; the caller converts the spacing of its nodes on its radius (`LmFocusLayout>>place:at:in:`).

## Usage

`LmFocusLayout>>place:at:in:` sends `pack:separations:` with the targets in increasing order and the separation from each node to the next; I answer the angles, in the same order, and am not kept.

## Invariants and Assumptions

- The targets are radians in increasing order; the separations add up to at most 2 pi (the radius of the ring was chosen so).
"
Class {
	#name : 'LmRingPacking',
	#superclass : 'Object',
	#instVars : [
		'targets',
		'separations'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'examples' }
LmRingPacking class >> exampleCrowded [
	"Inspect the angles of four crowded nodes: spread around their mean, 0.5 apart, -0.6 -0.1 0.4 0.9 or so."

	<example>
	^ self instanceCrowded angles inspect
]

{ #category : 'computing' }
LmRingPacking class >> increasingFit: aCollection [
	"Answer the non-decreasing sequence closest to aCollection in least squares (pool adjacent violators): runs that go down are replaced by their mean."

	| blocks |
	blocks := OrderedCollection new.
	aCollection do: [ :each |
		blocks add: (Array with: each with: 1).
		[ blocks size > 1 and: [ (blocks at: blocks size - 1) first > blocks last first ] ] whileTrue: [
			| last previous count |
			last := blocks removeLast.
			previous := blocks removeLast.
			count := previous second + last second.
			blocks add: (Array with: previous first * previous second + (last first * last second) / count with: count) ] ].
	^ Array streamContents: [ :stream | blocks do: [ :each | each second timesRepeat: [ stream nextPut: each first ] ] ]
]

{ #category : 'instances' }
LmRingPacking class >> instanceCrowded [
	"Four nodes aiming at nearly the same angle, 0.5 radian apart at least."

	<sampleInstance>
	^ self targets: #( 0 0.1 0.2 0.3 ) separations: #( 0.5 0.5 0.5 0.5 )
]

{ #category : 'instance creation' }
LmRingPacking class >> pack: aCollectionOfAngles separations: aCollectionOfSeparations [
	"Answer the angles of nodes around a circle closest to aCollectionOfAngles (radians, increasing), each node at least its separation (aCollectionOfSeparations, to the next node, the last to the first) from the next."

	^ (self targets: aCollectionOfAngles separations: aCollectionOfSeparations) angles
]

{ #category : 'instance creation' }
LmRingPacking class >> targets: aCollectionOfAngles separations: aCollectionOfSeparations [

	^ self new setTargets: aCollectionOfAngles separations: aCollectionOfSeparations
]

{ #category : 'running' }
LmRingPacking >> angles [
	"Answer an angle for each target, in their order around the circle, as close as possible to it (least squares), each at least its separation before the next one, the last one before the first one around."

	| size start cumulated fitted angles |
	size := targets size.
	size < 2 ifTrue: [ ^ targets copy ].
	start := self startIndex.
	cumulated := self cumulatedFrom: start.
	fitted := self class increasingFit: ((self unwrappedFrom: start) with: cumulated collect: [ :angle :sum | angle - sum ]).
	fitted := self clamp: fitted within: self slack.
	angles := Array new: size.
	1 to: size do: [ :offset | angles at: start + offset - 2 \\ size + 1 put: (fitted at: offset) + (cumulated at: offset) ].
	^ angles
]

{ #category : 'private' }
LmRingPacking >> clamp: aCollection within: aSlack [
	"Answer aCollection (increasing) squeezed around its middle to a range of aSlack at most, so that the last angle stays its separation before the first one around the circle."

	| middle |
	aCollection last - aCollection first <= aSlack ifTrue: [ ^ aCollection ].
	middle := aCollection first + aCollection last / 2.
	^ aCollection collect: [ :each | (each max: middle - (aSlack / 2)) min: middle + (aSlack / 2) ]
]

{ #category : 'private' }
LmRingPacking >> cumulatedFrom: aStart [
	"Answer, for each target from the one at aStart around, the sum of the separations before it."

	| cumulated |
	cumulated := Array new: targets size.
	cumulated at: 1 put: 0.
	2 to: targets size do: [ :offset |
	cumulated at: offset put: (cumulated at: offset - 1) + (separations at: aStart + offset - 3 \\ targets size + 1) ].
	^ cumulated
]

{ #category : 'initialization' }
LmRingPacking >> setTargets: aCollection separations: anotherCollection [

	targets := aCollection asArray.
	separations := anotherCollection asArray
]

{ #category : 'private' }
LmRingPacking >> slack [
	"Answer the angle left around the circle once every separation is kept."

	^ 2 * Float pi - (separations inject: 0 into: [ :sum :each | sum + each ]) max: 0
]

{ #category : 'private' }
LmRingPacking >> startIndex [
	"Answer the index of the target after the widest gap between two targets around the circle: the ring is cut there."

	| best widest |
	best := 1.
	widest := -1.
	1 to: targets size do: [ :index |
		| gap |
		gap := (targets at: index) - (targets atWrap: index - 1).
		gap < 0 ifTrue: [ gap := gap + (2 * Float pi) ].
		gap > widest ifTrue: [
			widest := gap.
			best := index ] ].
	^ best
]

{ #category : 'private' }
LmRingPacking >> unwrappedFrom: aStart [
	"Answer the targets from the one at aStart around, each one turned by full turns to be at least the first."

	^ (0 to: targets size - 1) collect: [ :offset |
		  | angle |
		  angle := targets at: aStart + offset - 1 \\ targets size + 1.
		  [ angle < (targets at: aStart) ] whileTrue: [ angle := angle + (2 * Float pi) ].
		  angle ]
]
