"
I lay out a level around one node, its focus (AntV G6's radial): the focus in the middle, every other node on the ring of its distance from the focus, counted in edges taken both ways, and the nodes the focus cannot reach on one more ring outside. I suit exploring around one class or package: its neighbors, then theirs. See `LmConcentricLayout` for the rings.

```
            [x]           [y]           ring 2: two edges away
                 [a]   [b]               ring 1: neighbors of f
           [z]     [f]                   the focus in the middle
                 [c]
                                [u]      last ring: unreachable
```

## Examples

```
LmFocusLayout exampleAroundAClass
```

## Design Rationale

- Unlike `LmRadialTreeLayout`, which draws a spanning tree, every edge counts here: a node joined to the focus by any path is on the ring of its shortest one.
- I am a concentric layout whose rings are distances: I only replace how nodes are sorted into rings (`ringsOf:`), and keep ring radii, `ringGap`, `equidistant` and the circle parameters. `levelWidth` and `value:` mean nothing here.
- Within a ring, nodes follow the order of a breadth-first walk from the focus, so the children of a node come next to each other and their sectors follow those of their parents. G6 then relaxes the angles; I do not.
- The focus is a model (`focus:`); when it is not set or not in the level, the first node is the focus.

## Usage

1. Users create me (`LmFocusLayout new`), set the focus model and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters are those of `LmConcentricLayout` but its level width; `focus:` is not a parameter, a model cannot be edited in a form.
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmFocusLayout',
	#superclass : 'LmConcentricLayout',
	#instVars : [
		'focus'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmFocusLayout class >> description [

	^ 'Puts one node in the middle and every other node on the ring of its distance from it, edges taken both ways.'
]

{ #category : 'examples' }
LmFocusLayout class >> exampleAroundAClass [
	"Inspect the large class tree laid out around its first class."

	<example>
	^ self largeTreeSample graph computeLayout inspect
]

{ #category : 'instances' }
LmFocusLayout class >> instanceEquidistant [
	"Rings evenly spaced, so that distances from the focus read at a glance."

	<sampleInstance>
	^ self new
		  equidistant: true;
		  yourself
]

{ #category : 'describing' }
LmFocusLayout class >> layoutName [

	^ 'Around a focus'
]

{ #category : 'describing' }
LmFocusLayout class >> valueParametersOn: aBuilder [
	"Rings are distances from the focus: no value makes them."

	
]

{ #category : 'accessing' }
LmFocusLayout >> focus [

	^ focus
]

{ #category : 'accessing' }
LmFocusLayout >> focus: aModel [
	"Put the node of aModel in the middle; the first node when nil or not in the level."

	focus := aModel
]

{ #category : 'placing' }
LmFocusLayout >> place: aLevel [
	"Put the focus in the middle and the other nodes on the rings of their distance from it, each ring in breadth-first order."

	| placement rings radii |
	placement := LmPlacement on: aLevel.
	aLevel isEmpty ifTrue: [ ^ placement ].
	rings := (self ringsOf: aLevel) collect: [ :each | (aLevel restrictedTo: each) reorderedAs: each ].
	radii := self radiiOf: rings.
	rings with: radii do: [ :ring :radius | self placeRingOf: ring in: placement atLeast: radius ].
	^ placement
]

{ #category : 'private' }
LmFocusLayout >> ringsOf: aLevel [
	"Answer the nodes of aLevel by distance from the focus, edges taken both ways, in the order of a breadth-first walk from it; the nodes it cannot reach make one last ring."

	| start rings seen ring unreachable |
	start := aLevel nodes detect: [ :each | each model = focus ] ifNone: [ aLevel nodes first ].
	seen := IdentitySet with: start.
	rings := OrderedCollection new.
	ring := OrderedCollection with: start.
	[ ring isEmpty ] whileFalse: [
		| next |
		rings add: ring.
		next := OrderedCollection new.
		ring do: [ :node |
			(aLevel neighborsOf: node) do: [ :each |
				(seen includes: each) ifFalse: [
					seen add: each.
					next add: each ] ] ].
		ring := next ].
	unreachable := aLevel nodes reject: [ :each | seen includes: each ].
	unreachable ifNotEmpty: [ rings add: unreachable ].
	^ rings
]
