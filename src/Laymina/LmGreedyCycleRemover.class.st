"
I am a cycle removal phase of `LmSugiyamaLayout`, an alternative to the default `LmDepthFirstCycleRemover`: I make the connections of a level acyclic by reversing as few of them as a greedy heuristic can (Eades, Lin and Smyth). `acyclicConnectionsOf:` answers, for each connection, the one used for layering.

A layered drawing points every edge the same way, top to bottom, so a graph with cycles cannot be drawn as it is: some edges have to be reversed for layering, and they are then drawn going back up, against the flow. Each reversed edge is one the reader sees going the wrong way, so the fewer the better. Finding the fewest (a minimum feedback arc set) is NP-hard, so layouts use heuristics.

A depth-first walk reverses the edges leading back to a node being visited, which depends on where the walk starts. With the nodes in the order a, b, c, d:

```
edges: a->b  b->c  c->a  b->d  d->a        cycles: a b c and a b d

depth-first from a:  a->b->c, then c->a goes back  -> reverse c->a
                     b->d,    then d->a goes back  -> reverse d->a
                     2 edges drawn upward
best:                reverse a->b alone, which breaks both cycles
```

I build an order of the nodes and reverse only the connections pointing backwards in it:

1. A sink (no outgoing connection left) goes to the right end and is removed, as long as there are sinks.
2. Otherwise a source (no incoming connection left) goes to the left end and is removed.
3. With neither left, every remaining node is on a cycle: the one with the largest outgoing minus incoming connections, the one that most ""wants"" to be on top, goes to the left end.

On the example, b has one more outgoing than incoming connection and goes first; c, d and a then become sources. The order is b c d a, and only a->b points backwards.

## Examples

```
LmGreedyCycleRemover exampleTwoCycles.
LmSugiyamaLayout exampleCycleRemovers
```

## Design Rationale

- **I am not the default, on measures.** I reverse fewer connections than `LmDepthFirstCycleRemover` on every graph tried (class reference graphs of the image: Laymina 13 instead of 21, Bloc 32 instead of 38, Spec2-Core 9 instead of 11). Yet the drawings, measured with `LmLayoutMetrics` and the other phases unchanged, have fewer bends but often more crossings: on twelve packages, crossings went up on five (Laymina 264 to 474, Bloc 4165 to 5489), down on one (Bloc package dependencies, 127 to 33) and did not change on six. The depth-first walk follows the insertion order, which keeps related nodes together, and the later phases profit from it; fewer reversed edges is not the same as a better drawing. Choose me when edges against the flow matter most, as in dependency or state graphs read top to bottom.
- **dot itself breaks cycles depth-first**; this greedy heuristic is the default of dagre and ELK.
- **Deterministic.** Ties go to the first node in level order, so the same graph always gives the same result.
- Loops and parallel edges do not count: I work on the distinct connections of the level (`LmLevel>>connections`).
- The order I compute serves only to choose the reversed connections; the layerer computes the layers from the acyclic connections.

## Usage

`LmSugiyamaLayout>>cycleRemover:` installs me (`LmSugiyamaLayout class>>instanceGreedyCycleRemoval`); the layout sends me `acyclicConnectionsOf:` once per connected component. I am stateless, so one instance can serve many layouts.

## Implementation Notes

- Each step scans the remaining nodes for a sink or a source, so the cost is quadratic in the number of nodes in the worst case: 400 nodes and 605 connections take a few milliseconds. Eades, Lin and Smyth keep the nodes in buckets by outgoing minus incoming connections to make it linear; worth doing if large graphs show me in profiles.
- The heuristic guarantees at most |E|/2 - |V|/6 reversed connections; a depth-first walk has no such bound.

Reference: P. Eades, X. Lin, W. F. Smyth, A fast and effective heuristic for the feedback arc set problem, Information Processing Letters 47, 1993.
"
Class {
	#name : 'LmGreedyCycleRemover',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmGreedyCycleRemover class >> exampleTwoCycles [
	"Inspect how two cycles sharing an edge, a b c and a b d, are made acyclic: only the shared edge from a to b is reversed, where a depth-first walk from a reverses the two edges back to a."

	<example>
	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 20 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #c #a ) #( #b #d ) #( #d #a ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ (self instanceDefault acyclicConnectionsOf: (LmLevel childrenOf: graph)) inspect
]

{ #category : 'instances' }
LmGreedyCycleRemover class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'removing cycles' }
LmGreedyCycleRemover >> acyclicConnectionsOf: aLevel [
	"Answer a Dictionary mapping each connection of aLevel (source -> target) to the connection used for layering: itself, or reversed when it points backwards in the order of the nodes I compute."

	| positions result |
	positions := IdentityDictionary new.
	(self orderOf: aLevel) doWithIndex: [ :each :index | positions at: each put: index ].
	result := Dictionary new.
	aLevel connections do: [ :each |
		result at: each put: ((positions at: each key) < (positions at: each value)
			 ifTrue: [ each ]
			 ifFalse: [ each value -> each key ]) ].
	^ result
]

{ #category : 'private' }
LmGreedyCycleRemover >> leftmostOf: remaining successors: successors predecessors: predecessors [
	"Answer the first source of remaining or, without any, the first node with the most outgoing minus incoming connections."

	^ remaining
		  detect: [ :each | (predecessors at: each) isEmpty ]
		  ifNone: [ remaining detectMax: [ :each | (successors at: each) size - (predecessors at: each) size ] ]
]

{ #category : 'private' }
LmGreedyCycleRemover >> orderOf: aLevel [
	"Answer the nodes of aLevel in an order where few connections point backwards (Eades, Lin and Smyth): sinks go to the right end, sources to the left end, and when there are neither, the node with the most outgoing minus incoming connections goes to the left end."

	| successors predecessors remaining left right |
	successors := self setsOf: [ :each | aLevel successorsOf: each ] for: aLevel nodes.
	predecessors := self setsOf: [ :each | aLevel predecessorsOf: each ] for: aLevel nodes.
	remaining := aLevel nodes asOrderedCollection.
	left := OrderedCollection new.
	right := OrderedCollection new.
	[ remaining isEmpty ] whileFalse: [
		| next |
		next := remaining
			        detect: [ :each | (successors at: each) isEmpty ]
			        ifFound: [ :sink | right addFirst: sink ]
			        ifNone: [ left add: (self leftmostOf: remaining successors: successors predecessors: predecessors) ].
		self
			remove: next
			from: remaining
			successors: successors
			predecessors: predecessors ].
	^ left , right
]

{ #category : 'private' }
LmGreedyCycleRemover >> remove: aNode from: remaining successors: successors predecessors: predecessors [

	remaining remove: aNode.
	(successors at: aNode) do: [ :each | (predecessors at: each) remove: aNode ].
	(predecessors at: aNode) do: [ :each | (successors at: each) remove: aNode ]
]

{ #category : 'private' }
LmGreedyCycleRemover >> setsOf: aBlock for: aCollectionOfNodes [

	| sets |
	sets := IdentityDictionary new.
	aCollectionOfNodes do: [ :each | sets at: each put: (aBlock value: each) asIdentitySet ].
	^ sets
]
